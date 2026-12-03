import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:xml/xml.dart';

import '../models/search_result.dart';

/// 在线结果是网页摘要，不能视作已核验的题库标准答案。
class OnlineSearchService {
  OnlineSearchService({Future<String> Function(Uri)? fetch})
      : _fetch = fetch ?? _download;

  final Future<String> Function(Uri) _fetch;
  static const timeout = Duration(seconds: 12);

  Future<SearchResult> search(String query) async {
    final uri = Uri.https('www.bing.com', '/search', {
      'format': 'rss',
      'q': '$query 参考答案',
      'setlang': 'zh-Hans',
    });
    try {
      final body = await _fetch(uri).timeout(timeout);
      final document = XmlDocument.parse(body);
      if (document.rootElement.name.local != 'rss') {
        throw const FormatException('搜索服务未返回 RSS');
      }
      final candidates =
          <({String title, String summary, Uri url, double score})>[];
      for (final item in document.findAllElements('item')) {
        final title = _plainText(item.getElement('title')?.innerText ?? '');
        final summary =
            _plainText(item.getElement('description')?.innerText ?? '');
        final url =
            Uri.tryParse(item.getElement('link')?.innerText.trim() ?? '');
        if (title.isEmpty ||
            summary.isEmpty ||
            url == null ||
            !['https', 'http'].contains(url.scheme) ||
            url.host.isEmpty) {
          continue;
        }
        final score = _relevance(query, '$title $summary');
        if (score < 0.35) continue;
        candidates
            .add((title: title, summary: summary, url: url, score: score));
      }
      candidates.sort((a, b) => b.score.compareTo(a.score));
      if (candidates.isEmpty) return _missing(query, '联网搜索未找到相关参考内容');
      final selected = candidates.take(3).toList();
      return SearchResult(
        question: query,
        answer:
            '网络参考（网页摘要，请核对题干和选项）\n\n${selected.asMap().entries.map((entry) => '${entry.key + 1}. ${entry.value.title}\n${entry.value.summary}\n${entry.value.url}').join('\n\n')}',
        source: '联网搜索 · 必应（网页摘要，未经核验）',
        searchTime: DateTime.now(),
      );
    } on TimeoutException {
      return _missing(query, '联网搜索超时，请稍后重试');
    } on SocketException {
      return _missing(query, '联网搜索失败，请检查网络后重试');
    } catch (_) {
      return _missing(query, '联网搜索暂不可用，请稍后重试');
    }
  }

  static SearchResult _missing(String query, String reason) => SearchResult(
        question: query,
        source: reason,
        searchTime: DateTime.now(),
        isFound: false,
      );

  static String _plainText(String text) => text
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  // 保留数字，避免把数值不同的题目当作同一道题。
  static double _relevance(String query, String text) {
    String normalize(String value) =>
        value.toLowerCase().replaceAll(RegExp(r'[^一-龥a-z0-9]'), '');
    final needle = normalize(query);
    final haystack = normalize(text);
    if (needle.isEmpty) return 0;
    if (haystack.contains(needle)) return 1;
    if (needle.length < 4) return 0;
    final pairs = <String>{
      for (var i = 0; i < needle.length - 1; i++) needle.substring(i, i + 2),
    };
    return pairs.where(haystack.contains).length / pairs.length;
  }

  static Future<String> _download(Uri uri) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      return await (() async {
        final request = await client.getUrl(uri);
        request.headers.set(HttpHeaders.acceptHeader,
            'application/rss+xml, application/xml, text/xml');
        final response = await request.close();
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('搜索服务返回 ${response.statusCode}');
        }
        final bytes = <int>[];
        await for (final chunk in response) {
          bytes.addAll(chunk);
          if (bytes.length > 1024 * 1024) {
            throw const FormatException('搜索响应过大');
          }
        }
        return utf8.decode(bytes);
      })()
          .timeout(timeout);
    } finally {
      client.close(force: true);
    }
  }
}
