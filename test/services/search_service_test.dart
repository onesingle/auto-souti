import 'package:auto_souti/models/question.dart';
import 'package:auto_souti/models/search_result.dart';
import 'package:auto_souti/services/search_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> calls;
  late List<SearchResult> history;
  late List<Question> exact;
  late List<Question> fuzzy;
  late bool enabled;
  late SearchService service;
  setUp(() {
    calls = [];
    history = [];
    exact = [];
    fuzzy = [];
    enabled = true;
    service = SearchService.forTesting(
      searchLocal: (query, {int limit = 10, int? bankId}) async {
        calls.add('local:$limit:$bankId');
        return limit == 1 ? exact : fuzzy;
      },
      saveHistory: (result) async => history.add(result),
      searchOnline: (query) async {
        calls.add('online');
        return SearchResult(
            question: query,
            answer: '网络参考',
            source: '联网搜索',
            searchTime: DateTime.now());
      },
      onlineEnabled: () async => enabled,
    );
  });

  test('本地原文命中不联网，只保存一条历史', () async {
    exact = [Question(bankId: 7, question: '中国的首都是哪里？', answer: '北京')];
    final result = await service.search('中国的首都是哪里？', bankId: 7);
    expect(result.answer, '北京');
    expect(calls, ['local:1:7']);
    expect(history.single, same(result));
  });

  test('本地模糊命中不联网，保留所选题库范围', () async {
    fuzzy = [Question(bankId: 7, question: '中国的首都是哪里', answer: '北京')];
    final result = await service.search('中国的首都是哪里？', bankId: 7);
    expect(result.answer, '北京');
    expect(result.source, contains('相似度'));
    expect(calls, ['local:1:7', 'local:5:7']);
    expect(history, hasLength(1));
  });

  test('本地都未命中才联网并保存结果', () async {
    final result = await service.search('中国的首都是哪里？');
    expect(calls, ['local:1:null', 'local:5:null', 'online']);
    expect(result.answer, '网络参考');
    expect(history.single, same(result));
  });

  test('相似度不足也回退联网', () async {
    fuzzy = [Question(bankId: 1, question: '完全不同的其他内容', answer: 'A')];
    await service.search('中国的首都是哪里？');
    expect(calls.last, 'online');
  });

  test('关闭联网后保持仅本地搜题', () async {
    enabled = false;
    final result = await service.search('本地没有的题目');
    expect(result.isFound, false);
    expect(calls, isNot(contains('online')));
    expect(history.single, same(result));
  });

  test('空输入不搜索也不写入历史', () async {
    expect((await service.search('  ')).isFound, false);
    expect(calls, isEmpty);
    expect(history, isEmpty);
  });
}
