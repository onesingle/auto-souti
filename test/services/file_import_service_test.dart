import 'dart:io';
import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:auto_souti/services/file_import_service.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

void main() {
  final service = FileImportService();
  late Directory directory;
  const header = '题目,选项A,选项B,选项C,选项D,答案';

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('auto_souti_import_');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  Future<String> writeCsv(String content,
      {String name = 'questions.csv'}) async {
    final file = File('${directory.path}/$name');
    await file.writeAsString(content);
    return file.path;
  }

  Future<String> writeExcel(List<List<String>> rows) async {
    final workbook = Excel.createExcel();
    final sheet = workbook[workbook.getDefaultSheet()!];
    for (final row in rows) {
      sheet.appendRow(row.map(TextCellValue.new).toList());
    }
    final file = File('${directory.path}/questions.xlsx');
    await file.writeAsBytes(workbook.encode()!);
    return file.path;
  }

  group('CSV 导入', () {
    for (final eol in ['\n', '\r\n', '\r']) {
      test('支持换行符 ${eol.codeUnits}', () async {
        final path = await writeCsv('$header$eol题目,1,2,3,4,B$eol');
        final questions = await service.importFromCsv(path, 7);
        expect(questions, hasLength(1));
        expect(questions.single.bankId, 7);
        expect(questions.single.answer, 'B');
      });
    }

    test('保留数字文本、前导零，并支持大写扩展名', () async {
      final path = await writeCsv(
        '$header\n 题目 ,001,002,003,004,001',
        name: 'questions.CSV',
      );
      final questions = await service.importFile(path, 2);
      expect(questions.single.question, '题目');
      expect(questions.single.optionA, '001');
      expect(questions.single.answer, '001');
    });

    test('支持 UTF-8 BOM、逗号和引号内换行', () async {
      final path = await writeCsv(
        '\uFEFF$header\n"第一行,\n第二行",A,B,C,D,"答案""引号"\n',
      );
      final questions = await service.importFile(path, 1);
      expect(questions.single.question, '第一行,\n第二行');
      expect(questions.single.answer, '答案"引号');
    });

    test('跳过空白行', () async {
      final path = await writeCsv('\n$header\n,,,,,\n题目,,,,,答案\n');
      expect(await service.importFile(path, 1), hasLength(1));
    });

    for (final content in ['', header, '$header\n,,,,,']) {
      test('拒绝没有有效题目的文件：$content', () async {
        final path = await writeCsv(content);
        await expectLater(service.importFile(path, 1), throwsFormatException);
      });
    }

    test('拒绝缺少列的行并提示行号', () async {
      final path = await writeCsv('$header\n题目,A,B');
      await expectLater(
        service.importFile(path, 1),
        throwsA(isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('第 2 行不足 6 列'),
        )),
      );
    });

    for (final row in [',A,B,C,D,A', '题目,A,B,C,D,']) {
      test('拒绝空题目或空答案：$row', () async {
        final path = await writeCsv('$header\n$row');
        await expectLater(service.importFile(path, 1), throwsFormatException);
      });
    }

    test('拒绝未闭合的引号', () async {
      final path = await writeCsv('$header\n"题目,A,B,C,D,A');
      await expectLater(service.importFile(path, 1), throwsFormatException);
    });
  });

  group('Excel 导入', () {
    test('保留中文日期选项的显示内容', () async {
      final workbook = Excel.createExcel();
      final sheet = workbook[workbook.getDefaultSheet()!];
      sheet.appendRow(header.split(',').map(TextCellValue.new).toList());
      sheet.appendRow([
        TextCellValue('日期题目'),
        const DateCellValue(year: 2024, month: 4, day: 30),
        TextCellValue('其他'),
        null,
        null,
        TextCellValue('A')
      ]);
      sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 1))
              .cellStyle =
          CellStyle(numberFormat: NumFormat.custom(formatCode: 'm"月"d"日"'));
      final archive = ZipDecoder().decodeBytes(workbook.encode()!);
      final styles = archive.findFile('xl/styles.xml')!;
      final document =
          XmlDocument.parse(utf8.decode(styles.content as List<int>));
      final custom = document.findAllElements('numFmt').firstWhere(
          (format) => format.getAttribute('formatCode') == 'm"月"d"日"');
      final customId = custom.getAttribute('numFmtId');
      custom.parent!.children.remove(custom);
      for (final format in document.findAllElements('xf')) {
        if (format.getAttribute('numFmtId') == customId)
          format.setAttribute('numFmtId', '58');
      }
      final contents = utf8.encode(document.toXmlString());
      archive.addFile(ArchiveFile(styles.name, contents.length, contents));
      final file = File('${directory.path}/date.xlsx');
      await file.writeAsBytes(ZipEncoder().encode(archive)!);

      final question = (await service.importFile(file.path, 1)).single;
      expect(question.optionA, '4月30日');
    });

    test('兼容低编号自定义数字格式且不改写源文件', () async {
      final path = await writeExcel([
        header.split(','),
        ['题目', '001', '002', '003', '004', 'B'],
      ]);
      final file = File(path);
      final archive = ZipDecoder().decodeBytes(await file.readAsBytes());
      final styles = archive.findFile('xl/styles.xml')!;
      final document =
          XmlDocument.parse(utf8.decode(styles.content as List<int>));
      final existing = document.findAllElements('numFmts').toList();
      final formats =
          existing.isEmpty ? XmlElement(XmlName('numFmts')) : existing.first;
      if (existing.isEmpty) document.rootElement.children.add(formats);
      formats.children.add(XmlElement(XmlName('numFmt'), [
        XmlAttribute(XmlName('numFmtId'), '41'),
        XmlAttribute(XmlName('formatCode'), '#,##0'),
      ]));
      formats.setAttribute('count', '${formats.findElements('numFmt').length}');
      final contents = utf8.encode(document.toXmlString());
      archive.addFile(ArchiveFile(styles.name, contents.length, contents));
      final sourceBytes = ZipEncoder().encode(archive)!;
      await file.writeAsBytes(sourceBytes);

      final questions = await service.importFile(path, 1);
      expect(questions.single.question, '题目');
      expect(questions.single.optionA, '001');
      expect(await file.readAsBytes(), sourceBytes);
    });

    test('按表头读取题干、答案及超过四个的选项', () async {
      final path = await writeExcel([
        ['序号', '题型', '题干', '答案', '选项1', '选项2', '选项3', '选项4', '选项5', '选项6'],
        ['', '多选题', '题目', 'AEF', '甲', '乙', '丙', '丁', '戊', '己'],
      ]);
      final question = (await service.importFile(path, 1)).single;
      expect(question.question, '题目');
      expect(question.answer, 'AEF');
      expect(question.optionA, '甲');
      expect(question.extraOptions, ['戊', '己']);
    });

    test('同一题库可混合四选项和六选项题目，末尾空选项不导致导入失败', () async {
      final path = await writeExcel([
        ['题干', '答案', '选项1', '选项2', '选项3', '选项4', '选项5', '选项6'],
        ['四选项题目', 'A', '甲', '乙', '丙', '丁', '', ''],
        ['五选项题目', 'AE', '甲', '乙', '丙', '丁', '戊', ''],
        ['六选项题目', 'AF', '甲', '乙', '丙', '丁', '戊', '己'],
        ['判断题目', '对', '', '', '', '', '', ''],
      ]);
      final preview = await service.previewFile(path, 1);
      expect(preview.questions, hasLength(4));
      expect(preview.warnings, isEmpty);
      expect(preview.questions[0].extraOptions, isEmpty);
      expect(preview.questions[1].extraOptions, ['戊']);
      expect(preview.questions[2].extraOptions, ['戊', '己']);
      expect(preview.questions[3].extraOptions, isEmpty);
    });

    test('默认导入所有有内容的工作表，可指定单个工作表', () async {
      final workbook = Excel.createExcel();
      for (final name in ['基础知识', '专业知识']) {
        workbook[name]
            .appendRow(header.split(',').map(TextCellValue.new).toList());
        workbook[name].appendRow(['题目$name', 'A', 'B', 'C', 'D', 'A']
            .map(TextCellValue.new)
            .toList());
      }
      final file = File('${directory.path}/multiple.xlsx');
      await file.writeAsBytes(workbook.encode()!);
      final questions = await service.importFile(file.path, 3);
      expect(
          questions.map((question) => question.question), ['题目基础知识', '题目专业知识']);
      expect(await service.importFromExcel(file.path, 3, sheetName: '专业知识'),
          hasLength(1));
    });

    test('预览报告缺失答案的行，严格导入仍拒绝不完整文件', () async {
      final path = await writeExcel([
        ['题干', '答案', '选项1', '选项2'],
        ['有效题目', 'A', '甲', '乙'],
        ['缺失答案', '', '甲', '乙'],
      ]);
      await expectLater(service.importFile(path, 1), throwsFormatException);
      final preview = await service.previewFile(path, 1);
      expect(preview.questions.single.question, '有效题目');
      expect(preview.warnings, hasLength(1));
      expect(preview.warnings.single, contains('第 3 行'));
    });

    test('无法识别表头时拒绝猜测列位置', () async {
      final path = await writeExcel([
        ['其他列', '未知列', 'A', 'B', 'C', 'D'],
        ['内容', '内容', 'A', 'B', 'C', 'D'],
      ]);
      await expectLater(service.previewFile(path, 1), throwsFormatException);
    });

    test('导入工作表并保留文本', () async {
      final path = await writeExcel([
        header.split(','),
        [' 题目 ', '001', '002', '003', '004', '001'],
      ]);
      final questions = await service.importFile(path, 9);
      expect(questions.single.bankId, 9);
      expect(questions.single.question, '题目');
      expect(questions.single.answer, '001');
    });

    test('拒绝空题目和空答案', () async {
      final path = await writeExcel([
        header.split(','),
        ['', 'A', 'B', 'C', 'D', 'A'],
      ]);
      await expectLater(service.importFile(path, 1), throwsFormatException);
    });

    test('拒绝只有表头的工作表', () async {
      final path = await writeExcel([header.split(',')]);
      await expectLater(service.importFile(path, 1), throwsFormatException);
    });

    test('指定工作表不存在时报告错误', () async {
      final path = await writeExcel([header.split(',')]);
      await expectLater(
        service.importFromExcel(path, 1, sheetName: '不存在'),
        throwsA(isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('不存在'),
        )),
      );
    });
  });

  test('拒绝不支持的文件类型', () async {
    await expectLater(
        service.importFile('questions.xls', 1), throwsArgumentError);
  });

  test('文件不存在时报告文件系统错误', () async {
    await expectLater(
      service.importFile('${directory.path}/missing.csv', 1),
      throwsA(isA<FileSystemException>()),
    );
  });
}
