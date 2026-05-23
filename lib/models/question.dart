class Question {
  final int? id;
  final int bankId;
  final String question;
  final String? optionA;
  final String? optionB;
  final String? optionC;
  final String? optionD;
  final String answer;

  Question({
    this.id,
    required this.bankId,
    required this.question,
    this.optionA,
    this.optionB,
    this.optionC,
    this.optionD,
    required this.answer,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bank_id': bankId,
      'question': question,
      'option_a': optionA,
      'option_b': optionB,
      'option_c': optionC,
      'option_d': optionD,
      'answer': answer,
    };
  }

  factory Question.fromMap(Map<String, dynamic> map) {
    return Question(
      id: map['id'],
      bankId: map['bank_id'],
      question: map['question'],
      optionA: map['option_a'],
      optionB: map['option_b'],
      optionC: map['option_c'],
      optionD: map['option_d'],
      answer: map['answer'],
    );
  }
}
