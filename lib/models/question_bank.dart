class QuestionBank {
  final int? id;
  final String name;
  final DateTime importTime;
  final int questionCount;

  QuestionBank({
    this.id,
    required this.name,
    required this.importTime,
    this.questionCount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'import_time': importTime.toIso8601String(),
      'question_count': questionCount,
    };
  }

  factory QuestionBank.fromMap(Map<String, dynamic> map) {
    return QuestionBank(
      id: map['id'],
      name: map['name'],
      importTime: DateTime.parse(map['import_time']),
      questionCount: map['question_count'],
    );
  }
}
