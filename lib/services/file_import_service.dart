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
    final file = File(filePath);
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
  }

  Future<List<Question>> importFromExcel(String filePath, int bankId) async {
    final file = File(filePath);
    final bytes = await file.readAsBytes();
    final excel = Excel.decodeBytes(bytes);

    List<Question> questions = [];

    for (var table in excel.tables.keys) {
      final sheet = excel.tables[table];
      if (sheet != null) {
        // 跳过表头
        for (int i = 1; i < sheet.maxRows; i++) {
          final row = sheet.row(i);
          if (row.length >= 6) {
            questions.add(Question(
              bankId: bankId,
              question: row[0]?.value.toString() ?? '',
              optionA: row[1]?.value.toString() ?? '',
              optionB: row[2]?.value.toString() ?? '',
              optionC: row[3]?.value.toString() ?? '',
              optionD: row[4]?.value.toString() ?? '',
              answer: row[5]?.value.toString() ?? '',
            ));
          }
        }
      }
    }

    return questions;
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
