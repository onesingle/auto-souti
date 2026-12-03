import 'package:auto_souti/services/file_import_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const filePath = String.fromEnvironment('QUESTION_BANK_TEST_FILE');
  const expectedCount = int.fromEnvironment('QUESTION_BANK_EXPECTED_COUNT');
  const expectedWarnings =
      int.fromEnvironment('QUESTION_BANK_EXPECTED_WARNINGS', defaultValue: -1);

  test('本地真实题库的导入结果与独立统计一致', () async {
    final preview = await FileImportService().previewFile(filePath, 0);
    expect(preview.questions, isNotEmpty);
    expect(
        preview.questions.every((question) =>
            question.question.trim().isNotEmpty &&
            question.answer.trim().isNotEmpty),
        isTrue);
    if (expectedCount > 0) expect(preview.questions.length, expectedCount);
    if (expectedWarnings >= 0)
      expect(preview.warnings.length, expectedWarnings);
    print('有效题目：${preview.questions.length}；缺失必要字段：${preview.warnings.length}');
  }, skip: filePath.isEmpty ? '通过 QUESTION_BANK_TEST_FILE 指定本地测试文件' : false);
}
