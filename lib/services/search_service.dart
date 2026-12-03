import '../models/question.dart';
import '../models/search_result.dart';
import 'database_service.dart';
import 'online_search_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SearchService {
  static final SearchService _instance = SearchService._internal();
  factory SearchService() => _instance;
  SearchService._internal();

  final DatabaseService _dbService = DatabaseService();
  final OnlineSearchService _onlineService = OnlineSearchService();

  late Future<List<Question>> Function(String, {int limit, int? bankId})
      _searchLocal = _dbService.searchQuestions;
  late Future<void> Function(SearchResult) _saveHistory = (result) async {
    await _dbService.insertSearchHistory(result);
  };
  late Future<SearchResult> Function(String) _searchOnline =
      _onlineService.search;
  late Future<bool> Function() _onlineEnabled = () async =>
      (await SharedPreferences.getInstance()).getBool('enableOnlineSearch') ??
      true;

  /// 独立依赖用于验证本地优先顺序，不影响应用中的单例。
  SearchService.forTesting({
    required Future<List<Question>> Function(String, {int limit, int? bankId})
        searchLocal,
    required Future<void> Function(SearchResult) saveHistory,
    required Future<SearchResult> Function(String) searchOnline,
    required Future<bool> Function() onlineEnabled,
  }) {
    _searchLocal = searchLocal;
    _saveHistory = saveHistory;
    _searchOnline = searchOnline;
    _onlineEnabled = onlineEnabled;
  }

  /// 搜索题目：先精确匹配，再模糊匹配
  Future<SearchResult> search(String query, {int? bankId}) async {
    query = query.trim();
    if (query.isEmpty) {
      return SearchResult(
          question: query, searchTime: DateTime.now(), isFound: false);
    }
    // 1. 精确匹配
    final exactResults = await _searchLocal(query, limit: 1, bankId: bankId);
    if (exactResults.isNotEmpty) {
      final result = SearchResult(
        question: query,
        answer: exactResults.first.answer,
        source: '本地题库',
        searchTime: DateTime.now(),
        isFound: true,
      );
      await _saveHistory(result);
      return result;
    }

    // 2. 清洗文本后模糊匹配
    final cleanedQuery = _cleanText(query);
    if (cleanedQuery.isNotEmpty) {
      final fuzzyResults =
          await _searchLocal(cleanedQuery, limit: 5, bankId: bankId);
      if (fuzzyResults.isNotEmpty) {
        // 计算相似度，选最佳匹配
        double bestScore = 0;
        Question? bestMatch;
        for (final q in fuzzyResults) {
          final cleanedQuestion = _cleanText(q.question);
          final score = _calculateSimilarity(cleanedQuery, cleanedQuestion);
          if (score > bestScore) {
            bestScore = score;
            bestMatch = q;
          }
        }

        if (bestScore > 0.6 && bestMatch != null) {
          final percent = (bestScore * 100).round();
          final result = SearchResult(
            question: query,
            answer: bestMatch.answer,
            source: '本地题库 (相似度: $percent%)',
            searchTime: DateTime.now(),
            isFound: true,
          );
          await _saveHistory(result);
          return result;
        }
      }
    }

    // 3. 本地全部匹配失败后，才允许联网。
    if (await _onlineEnabled()) {
      final result = await _searchOnline(query);
      await _saveHistory(result);
      return result;
    }

    // 4. 未找到
    final result = SearchResult(
      question: query,
      searchTime: DateTime.now(),
      isFound: false,
    );
    await _saveHistory(result);
    return result;
  }

  /// 清洗文本：去除标点、空格、数字
  String _cleanText(String text) {
    final buffer = StringBuffer();
    for (final char in text.runes) {
      final c = String.fromCharCode(char);
      // 保留中文字符和英文字母
      if (RegExp(r'[一-龥a-zA-Z]').hasMatch(c)) {
        buffer.write(c);
      }
    }
    return buffer.toString();
  }

  /// 计算两个字符串的字符级相似度
  double _calculateSimilarity(String s1, String s2) {
    if (s1.isEmpty || s2.isEmpty) return 0;
    if (s1 == s2) return 1;

    // 使用最长公共子序列计算相似度
    final len1 = s1.length;
    final len2 = s2.length;

    // dp[i][j] 表示 s1[0..i-1] 和 s2[0..j-1] 的 LCS 长度
    final dp = List.generate(len1 + 1, (_) => List.filled(len2 + 1, 0));

    for (int i = 1; i <= len1; i++) {
      for (int j = 1; j <= len2; j++) {
        if (s1[i - 1] == s2[j - 1]) {
          dp[i][j] = dp[i - 1][j - 1] + 1;
        } else {
          dp[i][j] = dp[i - 1][j] > dp[i][j - 1] ? dp[i - 1][j] : dp[i][j - 1];
        }
      }
    }

    final lcsLength = dp[len1][len2];
    return (2 * lcsLength) / (len1 + len2);
  }

  /// 获取搜索历史
  Future<List<SearchResult>> getSearchHistory() async {
    return await _dbService.getSearchHistory();
  }

  /// 清空搜索历史
  Future<void> clearSearchHistory() async {
    await _dbService.clearSearchHistory();
  }
}
