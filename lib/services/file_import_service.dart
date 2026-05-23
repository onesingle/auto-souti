import 'dart:io';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import '../models/question.dart';

class FileImportService {
  static final FileImportService _instance = FileImportService._internal();
  factory FileImportService() => _instance;
  FileImportService._internal();

  Future<List<Question>> importFromCsv(String filePath, int bankId) async {
    if (!filePath.toLowerCase().endsWith('.csv')) {
      throw ArgumentError('Expected a .csv file, got: $filePath');
    }

    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('File not found', filePath);
    }

    try {
      final csvString = await file.readAsString();
      final List<List<dynamic>> csvTable =
          const CsvToListConverter().convert(csvString);

      List<Question> questions = [];

      // 跳过表头
      for (int i = 1; i < csvTable.length; i++) {
        final row = csvTable[i];
        if (row.length >= 6) {
          questions.add(Question(
            bankId: bankId,
            question: row[0]?.toString() ?? '',
            optionA: row[1]?.toString() ?? '',
            optionB: row[2]?.toString() ?? '',
            optionC: row[3]?.toString() ?? '',
            optionD: row[4]?.toString() ?? '',
            answer: row[5]?.toString() ?? '',
          ));
        }
      }

      return questions;
    } on FormatException catch (e) {
      throw Exception('CSV file is malformed or uses an unsupported encoding: $e');
    } catch (e) {
      throw Exception('Failed to import CSV file: $e');
    }
  }

  Future<List<Question>> importFromExcel(
    String filePath,
    int bankId, {
    String? sheetName,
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
      final excel = Excel.decodeBytes(bytes);

      List<Question> questions = [];

      // 确定要导入的工作表：优先使用指定的 sheetName，否则取第一个工作表
      final keys = excel.tables.keys.toList();
      if (keys.isEmpty) {
        return questions;
      }

      final targetSheet = sheetName != null
          ? excel.tables[sheetName]
          : excel.tables[keys.first];

      if (targetSheet == null) {
        throw Exception(
          sheetName != null
              ? 'Sheet "$sheetName" not found in the workbook'
              : 'No readable sheet found in the workbook',
        );
      }

      // 跳过表头
      for (int i = 1; i < targetSheet.maxRows; i++) {
        final row = targetSheet.row(i);
        if (row.length >= 6) {
          questions.add(Question(
            bankId: bankId,
            question: row[0]?.value?.toString() ?? '',
            optionA: row[1]?.value?.toString() ?? '',
            optionB: row[2]?.value?.toString() ?? '',
            optionC: row[3]?.value?.toString() ?? '',
            optionD: row[4]?.value?.toString() ?? '',
            answer: row[5]?.value?.toString() ?? '',
          ));
        }
      }

      return questions;
    } catch (e) {
      if (e is ArgumentError || e is Exception && e.toString().contains('Sheet')) {
        rethrow;
      }
      throw Exception('Failed to import Excel file: $e');
    }
  }

  /// Unified entry point that picks the correct import method based on file extension.
  Future<List<Question>> importFile(String filePath, int bankId) async {
    final lower = filePath.toLowerCase();
    if (lower.endsWith('.csv')) {
      return importFromCsv(filePath, bankId);
    } else if (lower.endsWith('.xlsx')) {
      return importFromExcel(filePath, bankId);
    } else {
      throw ArgumentError(
        'Unsupported file type. Only .csv and .xlsx files are supported, got: $filePath',
      );
    }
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
