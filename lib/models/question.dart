import 'dart:convert';

class Question {
  final int? id;
  final int bankId;
  final String question;
  final String? optionA;
  final String? optionB;
  final String? optionC;
  final String? optionD;
  final String answer;
  final List<String> extraOptions;

  Question({
    this.id,
    required this.bankId,
    required this.question,
    this.optionA,
    this.optionB,
    this.optionC,
    this.optionD,
    required this.answer,
    this.extraOptions = const [],
  });

  Map<String, String> get options {
    final values = [optionA, optionB, optionC, optionD, ...extraOptions];
    return {
      for (var index = 0; index < values.length; index++)
        if (values[index]?.trim().isNotEmpty == true)
          String.fromCharCode(65 + index): values[index]!,
    };
  }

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
      'extra_options': jsonEncode(extraOptions),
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
      extraOptions: map['extra_options'] == null
          ? const []
          : List<String>.from(
              jsonDecode(map['extra_options'] as String) as List),
    );
  }
}
