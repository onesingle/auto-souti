import 'package:auto_souti/models/question.dart';
import 'package:auto_souti/models/question_bank.dart';
import 'package:auto_souti/services/database_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.tekartik.sqflite');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final service = DatabaseService();
  final calls = <MethodCall>[];
  var failBatch = false;
  final bank = QuestionBank(name: ' 测试题库 ', importTime: DateTime(2026, 12, 1));
  final questions = [
    Question(id: 8, bankId: 0, question: '测试题目', answer: 'A'),
  ];

  setUpAll(() async {
    databaseFactory = databaseFactorySqflitePlugin;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'getDatabasesPath':
          return '/tmp/auto_souti_test';
        case 'openDatabase':
          return {'id': 1};
        case 'query':
          if (!(call.arguments['sql'] as String).contains('user_version')) {
            return {'columns': <String>[], 'rows': <List<Object?>>[]};
          }
          return {
            'columns': ['user_version'],
            'rows': [
              [1]
            ],
          };
        case 'insert':
          return 42;
        case 'batch':
          if (failBatch) {
            throw PlatformException(code: 'sqlite_error', message: '写入失败');
          }
          return <Object?>[];
        default:
          return null;
      }
    });
    await service.database;
  });

  setUp(() {
    calls.clear();
    failBatch = false;
  });

  tearDownAll(() async {
    await (await service.database).close();
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('题库和题目在同一事务中写入，使用新题库 ID 和正确计数', () async {
    expect(await service.importQuestionBank(bank, questions), 42);

    final insert = calls.singleWhere((call) => call.method == 'insert');
    final insertArguments = insert.arguments as Map;
    expect(insertArguments['arguments'],
        ['测试题库', bank.importTime.toIso8601String(), 1]);
    final batch = calls.singleWhere((call) => call.method == 'batch');
    final operation = (batch.arguments['operations'] as List).single as Map;
    expect((operation['arguments'] as List).first, 42);
    expect(operation['sql'], isNot(contains('"id"')));
    final statements = calls
        .where((call) => call.method == 'execute')
        .map((call) => call.arguments['sql'] as String)
        .toList();
    expect(statements.first, startsWith('BEGIN'));
    expect(statements.last, 'COMMIT');
  });

  test('题目写入失败时请求回滚而不是提交题库', () async {
    failBatch = true;
    await expectLater(service.importQuestionBank(bank, questions),
        throwsA(isA<DatabaseException>()));
    final statements = calls
        .where((call) => call.method == 'execute')
        .map((call) => call.arguments['sql'])
        .toList();
    expect(statements, contains('ROLLBACK'));
    expect(statements, isNot(contains('COMMIT')));
  });

  test('空题库不会触发数据库写入', () async {
    await expectLater(
        service.importQuestionBank(bank, []), throwsArgumentError);
    expect(calls, isEmpty);
  });

  test('空题目或空答案不会触发数据库写入', () async {
    await expectLater(
      service.importQuestionBank(
          bank, [Question(bankId: 0, question: '题目', answer: ' ')]),
      throwsArgumentError,
    );
    expect(calls, isEmpty);
  });

  test('指定题库时查询限定 bank_id，不指定时搜索全部题库', () async {
    await service.searchQuestions('题目', bankId: 7);
    var query = calls.lastWhere((call) => call.method == 'query');
    expect(query.arguments['sql'], contains('AND bank_id = ?'));
    expect(query.arguments['arguments'], ['%题目%', 7]);
    await service.searchQuestions('题目');
    query = calls.lastWhere((call) => call.method == 'query');
    expect(query.arguments['sql'], isNot(contains('AND bank_id = ?')));
    expect(query.arguments['arguments'], ['%题目%']);
  });
}
