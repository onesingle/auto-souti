import 'dart:async';
import 'dart:io';

import 'package:auto_souti/models/search_result.dart';
import 'package:auto_souti/services/online_search_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const query = '中国的首都是哪里';
  const feed = '''<?xml version="1.0"?><rss><channel>
    <item><title>中国的首都是哪里？</title>
      <link>https://example.com/answer?q=1&amp;b=2</link>
      <description><![CDATA[<b>参考答案</b>：北京。]]></description></item>
    <item><title>游戏广告</title><link>https://example.com/ad</link>
      <description>最新游戏免费下载</description></item>
    <item><title>中国的首都是哪里</title><link>javascript:alert(1)</link>
      <description>北京</description></item>
  </channel></rss>''';

  test('编码中文查询，解析相关摘要与来源，过滤无关项和危险链接', () async {
    final service = OnlineSearchService(fetch: (uri) async {
      expect(uri.scheme, 'https');
      expect(uri.queryParameters['q'], '$query 参考答案');
      expect(uri.queryParameters['format'], 'rss');
      return feed;
    });
    final result = await service.search(query);
    expect(result.isFound, true);
    expect(result.answer, contains('参考答案：北京'));
    expect(result.answer, contains('https://example.com/answer?q=1&b=2'));
    expect(result.answer, isNot(contains('<b>')));
    expect(result.answer, isNot(contains('免费下载')));
    expect(result.answer, isNot(contains('javascript:')));
    expect(result.source, contains('未经核验'));
    expect(SearchResult.fromMap(result.toMap()).answer, result.answer);
  });

  test('无结果或只有无关结果时不冒充答案', () async {
    for (final body in ['<rss><channel/></rss>', feed]) {
      final result = await OnlineSearchService(fetch: (_) async => body)
          .search('完全不存在的微积分题目');
      expect(result.isFound, false);
      expect(result.answer, isNull);
      expect(result.source, contains('未找到相关'));
    }
  });

  test('断网、超时、验证码和损坏响应可正常返回失败提示', () async {
    for (final entry in <Object, String>{
      const SocketException('offline'): '检查网络',
      TimeoutException('timeout'): '超时',
      const HttpException('HTTP 503'): '暂不可用',
      '<html>captcha</html>': '暂不可用',
      'not xml': '暂不可用',
    }.entries) {
      final result = await OnlineSearchService(fetch: (_) async {
        if (entry.key is String) return entry.key as String;
        throw entry.key;
      }).search(query);
      expect(result.isFound, false);
      expect(result.source, contains(entry.value));
    }
  });

  test('实际未完成的请求在总超时后返回', () async {
    final completer = Completer<String>();
    final future =
        OnlineSearchService(fetch: (_) => completer.future).search(query);
    final result = await future;
    expect(result.isFound, false);
    expect(result.source, contains('超时'));
  }, timeout: const Timeout(Duration(seconds: 20)));
}
