import 'dart:io';
import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:csv/csv.dart';
import 'package:csv/csv_settings_autodetection.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:xml/xml.dart';
import '../models/question.dart';

class QuestionImportPreview {
  final List<Question> questions;
  final List<String> warnings;

  const QuestionImportPreview(
      {required this.questions, required this.warnings});
}

class FileImportService {
  static final FileImportService _instance = FileImportService._internal();
  factory FileImportService() => _instance;
  FileImportService._internal();

  Future<List<Question>> importFromCsv(
    String filePath,
    int bankId, {
    List<String>? skippedRows,
  }) async {
    if (!filePath.toLowerCase().endsWith('.csv')) {
      throw ArgumentError('Expected a .csv file, got: $filePath');
    }

    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('File not found', filePath);
    }

    try {
      final csvString = await file.readAsString();
      final csvTable = const CsvToListConverter(
        shouldParseNumbers: false,
        allowInvalid: false,
        csvSettingsDetector: FirstOccurrenceSettingsDetector(
          eols: ['\r\n', '\n', '\r'],
        ),
      ).convert(csvString.replaceFirst(RegExp(r'^\uFEFF'), ''));
      return _parseRows(csvTable, bankId, skippedRows: skippedRows);
    } on FormatException catch (e) {
      throw FormatException('CSV 格式或 UTF-8 编码错误：${e.message}');
    } catch (e) {
      throw Exception('Failed to import CSV file: $e');
    }
  }

  Future<List<Question>> importFromExcel(
    String filePath,
    int bankId, {
    String? sheetName,
    List<String>? skippedRows,
  }) async {
    if (!filePath.toLowerCase().endsWith('.xlsx')) {
      throw ArgumentError('Expected an .xlsx file, got: $filePath');
    }

    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('File not found', filePath);
    }

    try {
      final bytes = await file.readAsBytes();
      final excel = _decodeExcel(bytes);

      final keys = excel.tables.keys.toList();
      if (keys.isEmpty) {
        throw const FormatException('工作簿中没有可读取的工作表');
      }

      if (sheetName != null && !excel.tables.containsKey(sheetName)) {
        throw FormatException('工作表 "$sheetName" 不存在');
      }
      final questions = <Question>[];
      for (final name in sheetName == null ? keys : [sheetName]) {
        final rows = excel.tables[name]!.rows
            .map((row) => row.map(_cellText).toList())
            .toList();
        if (rows.every(
            (row) => row.every((cell) => cell?.trim().isEmpty != false))) {
          continue;
        }
        try {
          questions.addAll(_parseRows(
            rows,
            bankId,
            skippedRows: skippedRows,
            sheetName: name,
            allowEmpty: true,
          ));
        } on FormatException catch (error) {
          throw FormatException('工作表 "$name"：${error.message}');
        }
      }
      if (questions.isEmpty) {
        throw const FormatException('工作簿中没有可导入的题目');
      }
      return questions;
    } on FormatException {
      rethrow;
    } catch (e) {
      throw Exception('Failed to import Excel file: $e');
    }
  }

  Excel _decodeExcel(List<int> bytes) {
    try {
      return Excel.decodeBytes(bytes);
    } catch (error) {
      if (!error.toString().contains('custom numFmtId starts at 164') &&
          !error.toString().contains('missing numFmt for 58')) {
        rethrow;
      }
      final archive = ZipDecoder().decodeBytes(bytes);
      final styles = archive.findFile('xl/styles.xml');
      if (styles == null) rethrow;
      final document =
          XmlDocument.parse(utf8.decode(styles.content as List<int>));
      final formats = document.findAllElements('numFmt').toList();
      var nextId = 164;
      for (final format in formats) {
        final id = int.parse(format.getAttribute('numFmtId')!);
        if (id >= nextId) nextId = id + 1;
      }
      final replacements = <String, String>{};
      for (final format in formats) {
        final id = format.getAttribute('numFmtId')!;
        if (int.parse(id) < 164) {
          final replacement = replacements.putIfAbsent(id, () => '${nextId++}');
          format.setAttribute('numFmtId', replacement);
        }
      }
      if (!replacements.containsKey('58') &&
          document
              .findAllElements('xf')
              .any((format) => format.getAttribute('numFmtId') == '58')) {
        final existing = document.findAllElements('numFmts').toList();
        final container =
            existing.isEmpty ? XmlElement(XmlName('numFmts')) : existing.first;
        if (existing.isEmpty)
          document.rootElement.children.insert(0, container);
        final replacement = '${nextId++}';
        replacements['58'] = replacement;
        container.children.add(XmlElement(XmlName('numFmt'), [
          XmlAttribute(XmlName('numFmtId'), replacement),
          XmlAttribute(XmlName('formatCode'), 'm"月"d"日"'),
        ]));
        container.setAttribute(
            'count', '${container.findElements('numFmt').length}');
      }
      for (final format in document.findAllElements('xf')) {
        final replacement = replacements[format.getAttribute('numFmtId')];
        if (replacement != null) format.setAttribute('numFmtId', replacement);
      }
      final repaired = utf8.encode(document.toXmlString());
      archive.addFile(ArchiveFile(styles.name, repaired.length, repaired));
      return Excel.decodeBytes(ZipEncoder().encode(archive)!);
    }
  }

  String? _cellText(Data? cell) {
    final value = cell?.value;
    final format = cell?.cellStyle?.numberFormat.formatCode;
    final date = switch (value) {
      DateCellValue() => value.asDateTimeUtc(),
      DateTimeCellValue() => value.asDateTimeUtc(),
      _ => null,
    };
    if (date != null && format == 'm"月"d"日"') {
      return '${date.month}月${date.day}日';
    }
    final number = switch (value) {
      IntCellValue() => value.value,
      DoubleCellValue() => value.value,
      _ => null,
    };
    if (number != null && (format == '0%' || format == '0.00%')) {
      return '${(number * 100).toStringAsFixed(format == '0%' ? 0 : 2)}%';
    }
    return value?.toString();
  }

  List<Question> _parseRows(
    List<List<dynamic>> rows,
    int bankId, {
    List<String>? skippedRows,
    String? sheetName,
    bool allowEmpty = false,
  }) {
    final questions = <Question>[];
    int? questionColumn;
    int? answerColumn;
    final optionColumns = <int, int>{};
    for (var index = 0; index < rows.length; index++) {
      final row =
          rows[index].map((value) => value?.toString().trim() ?? '').toList();
      if (row.every((value) => value.isEmpty)) continue;
      if (questionColumn == null || answerColumn == null) {
        for (var column = 0; column < row.length; column++) {
          final header =
              row[column].replaceAll(RegExp(r'\s+'), '').toLowerCase();
          if (['题目', '题干', '问题', 'question'].contains(header)) {
            questionColumn = column;
          } else if (['答案', '正确答案', '参考答案', 'answer'].contains(header)) {
            answerColumn = column;
          } else {
            final match = RegExp(r'^(?:选项|option)([a-z]|[1-9][0-9]?)$')
                .firstMatch(header);
            if (match != null) {
              final label = match.group(1)!;
              final optionIndex = int.tryParse(label) != null
                  ? int.parse(label) - 1
                  : label.codeUnitAt(0) - 97;
              if (optionIndex >= 26) {
                throw const FormatException('最多支持 A-Z 共 26 个选项');
              }
              optionColumns[optionIndex] = column;
            }
          }
        }
        if (questionColumn == null || answerColumn == null) {
          throw const FormatException('无法识别表头，需要“题目/题干”和“答案”列');
        }
        continue;
      }
      final requiredColumns =
          (questionColumn > answerColumn ? questionColumn : answerColumn) + 1;
      final error = row.length < requiredColumns
          ? '第 ${index + 1} 行不足 $requiredColumns 列'
          : row[questionColumn].isEmpty || row[answerColumn].isEmpty
              ? '第 ${index + 1} 行的题目或答案为空'
              : null;
      if (error != null) {
        if (skippedRows == null) throw FormatException(error);
        skippedRows.add('${sheetName == null ? '' : '$sheetName：'}$error');
        continue;
      }
      final optionCount = optionColumns.keys.fold<int>(
          4, (count, value) => value + 1 > count ? value + 1 : count);
      final options = List<String>.filled(optionCount, '', growable: true);
      for (final entry in optionColumns.entries) {
        if (entry.value < row.length) options[entry.key] = row[entry.value];
      }
      while (options.length > 4 && options.last.isEmpty) {
        options.removeLast();
      }
      questions.add(Question(
        bankId: bankId,
        question: row[questionColumn],
        optionA: options[0],
        optionB: options[1],
        optionC: options[2],
        optionD: options[3],
        extraOptions: options.skip(4).toList(),
        answer: row[answerColumn],
      ));
    }
    if (questions.isEmpty && !allowEmpty) {
      throw const FormatException('文件中没有可导入的题目，请检查表头和数据');
    }
    return questions;
  }

  /// Unified entry point that picks the correct import method based on file extension.
  Future<List<Question>> importFile(
    String filePath,
    int bankId, {
    List<String>? skippedRows,
  }) async {
    final lower = filePath.toLowerCase();
    if (lower.endsWith('.csv')) {
      return importFromCsv(filePath, bankId, skippedRows: skippedRows);
    } else if (lower.endsWith('.xlsx')) {
      return importFromExcel(filePath, bankId, skippedRows: skippedRows);
    } else {
      throw ArgumentError(
        'Unsupported file type. Only .csv and .xlsx files are supported, got: $filePath',
      );
    }
  }

  Future<QuestionImportPreview> previewFile(String filePath, int bankId) async {
    final warnings = <String>[];
    final questions = await importFile(filePath, bankId, skippedRows: warnings);
    return QuestionImportPreview(questions: questions, warnings: warnings);
  }

  Future<String?> pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'csv'],
    );

    if (result != null) {
      return result.files.single.path;
    }
    return null;
  }
}
