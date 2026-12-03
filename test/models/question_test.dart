import 'package:flutter_test/flutter_test.dart';
import 'package:auto_souti/models/question.dart';

void main() {
  group('Question', () {
    test('额外选项可序列化且兼容旧数据库记录', () {
      final question = Question(
        bankId: 1,
        question: '多选题',
        optionA: '甲',
        optionB: '乙',
        extraOptions: ['戊', '', '庚'],
        answer: 'AEG',
      );
      final restored = Question.fromMap(question.toMap());
      expect(restored.extraOptions, ['戊', '', '庚']);
      expect(restored.options, {'A': '甲', 'B': '乙', 'E': '戊', 'G': '庚'});
      final legacyMap = question.toMap()..remove('extra_options');
      expect(Question.fromMap(legacyMap).extraOptions, isEmpty);
    });

    test('creates instance with required fields', () {
      final q = Question(
        bankId: 1,
        question: 'What is 2+2?',
        answer: 'A',
      );

      expect(q.id, isNull);
      expect(q.bankId, 1);
      expect(q.question, 'What is 2+2?');
      expect(q.optionA, isNull);
      expect(q.optionB, isNull);
      expect(q.optionC, isNull);
      expect(q.optionD, isNull);
      expect(q.answer, 'A');
    });

    test('creates instance with all fields', () {
      final q = Question(
        id: 10,
        bankId: 1,
        question: 'What is 2+2?',
        optionA: '3',
        optionB: '4',
        optionC: '5',
        optionD: '6',
        answer: 'B',
      );

      expect(q.id, 10);
      expect(q.bankId, 1);
      expect(q.question, 'What is 2+2?');
      expect(q.optionA, '3');
      expect(q.optionB, '4');
      expect(q.optionC, '5');
      expect(q.optionD, '6');
      expect(q.answer, 'B');
    });

    test('toMap returns correct map', () {
      final q = Question(
        id: 1,
        bankId: 2,
        question: 'Capital of France?',
        optionA: 'London',
        optionB: 'Paris',
        optionC: 'Berlin',
        optionD: 'Madrid',
        answer: 'B',
      );

      final map = q.toMap();

      expect(map['id'], 1);
      expect(map['bank_id'], 2);
      expect(map['question'], 'Capital of France?');
      expect(map['option_a'], 'London');
      expect(map['option_b'], 'Paris');
      expect(map['option_c'], 'Berlin');
      expect(map['option_d'], 'Madrid');
      expect(map['answer'], 'B');
    });

    test('toMap handles null options', () {
      final q = Question(
        bankId: 1,
        question: 'Fill in the blank',
        answer: 'some answer',
      );

      final map = q.toMap();

      expect(map['id'], isNull);
      expect(map['option_a'], isNull);
      expect(map['option_b'], isNull);
      expect(map['option_c'], isNull);
      expect(map['option_d'], isNull);
    });

    test('fromMap creates correct instance', () {
      final map = {
        'id': 3,
        'bank_id': 1,
        'question': 'What color is the sky?',
        'option_a': 'Red',
        'option_b': 'Blue',
        'option_c': 'Green',
        'option_d': 'Yellow',
        'answer': 'B',
      };

      final q = Question.fromMap(map);

      expect(q.id, 3);
      expect(q.bankId, 1);
      expect(q.question, 'What color is the sky?');
      expect(q.optionA, 'Red');
      expect(q.optionB, 'Blue');
      expect(q.optionC, 'Green');
      expect(q.optionD, 'Yellow');
      expect(q.answer, 'B');
    });

    test('fromMap handles null options', () {
      final map = {
        'id': 4,
        'bank_id': 1,
        'question': 'Open-ended question',
        'option_a': null,
        'option_b': null,
        'option_c': null,
        'option_d': null,
        'answer': 'open answer',
      };

      final q = Question.fromMap(map);

      expect(q.optionA, isNull);
      expect(q.optionB, isNull);
      expect(q.optionC, isNull);
      expect(q.optionD, isNull);
    });

    test('toMap and fromMap roundtrip preserves data', () {
      final original = Question(
        id: 7,
        bankId: 3,
        question: 'Roundtrip question?',
        optionA: 'A1',
        optionB: 'B1',
        optionC: 'C1',
        optionD: 'D1',
        answer: 'C',
      );

      final map = original.toMap();
      final restored = Question.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.bankId, original.bankId);
      expect(restored.question, original.question);
      expect(restored.optionA, original.optionA);
      expect(restored.optionB, original.optionB);
      expect(restored.optionC, original.optionC);
      expect(restored.optionD, original.optionD);
      expect(restored.answer, original.answer);
    });
  });
}
