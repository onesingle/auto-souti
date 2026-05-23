class SearchResult {
  final int? id;
  final String question;
  final String? answer;
  final String? source;
  final DateTime searchTime;
  final bool isFound;

  SearchResult({
    this.id,
    required this.question,
    this.answer,
    this.source,
    required this.searchTime,
    this.isFound = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question': question,
      'answer': answer,
      'source': source,
      'search_time': searchTime.toIso8601String(),
      'is_found': isFound ? 1 : 0,
    };
  }

  factory SearchResult.fromMap(Map<String, dynamic> map) {
    return SearchResult(
      id: map['id'],
      question: map['question'],
      answer: map['answer'],
      source: map['source'],
      searchTime: DateTime.parse(map['search_time']),
      isFound: map['is_found'] == 1,
    );
  }
}
