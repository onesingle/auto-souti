import '../models/question.dart';
import '../models/search_result.dart';
import 'database_service.dart';

class SearchService {
  static final SearchService _instance = SearchService._internal();
  factory SearchService() => _instance;
  SearchService._internal();

  final DatabaseService _dbService = DatabaseService();

  /// 搜索题目：先精确匹配，再模糊匹配
  Future<SearchResult> search(String query) async {
    // 1. 精确匹配
    final exactResults = await _dbService.searchQuestions(query, limit: 1);
    if (exactResults.isNotEmpty) {
      final result = SearchResult(
        question: query,
        answer: exactResults.first.answer,
        source: '本地题库',
        searchTime: DateTime.now(),
        isFound: true,
      );
      await _dbService.insertSearchHistory(result);
      return result;
    }

    // 2. 清洗文本后模糊匹配
    final cleanedQuery = _cleanText(query);
    if (cleanedQuery.isNotEmpty) {
      final fuzzyResults = await _dbService.searchQuestions(cleanedQuery, limit: 5);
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
          await _dbService.insertSearchHistory(result);
          return result;
        }
      }
    }

    // 3. 未找到
    final result = SearchResult(
      question: query,
      searchTime: DateTime.now(),
      isFound: false,
    );
    await _dbService.insertSearchHistory(result);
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
