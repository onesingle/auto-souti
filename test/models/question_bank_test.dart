import 'package:flutter_test/flutter_test.dart';
import 'package:auto_souti/models/question_bank.dart';

void main() {
  group('QuestionBank', () {
    test('creates instance with required fields', () {
      final now = DateTime.now();
      final bank = QuestionBank(name: 'Math Bank', importTime: now);

      expect(bank.id, isNull);
      expect(bank.name, 'Math Bank');
      expect(bank.importTime, now);
      expect(bank.questionCount, 0);
    });

    test('creates instance with all fields', () {
      final now = DateTime.now();
      final bank = QuestionBank(
        id: 1,
        name: 'Science Bank',
        importTime: now,
        questionCount: 50,
      );

      expect(bank.id, 1);
      expect(bank.name, 'Science Bank');
      expect(bank.importTime, now);
      expect(bank.questionCount, 50);
    });

    test('toMap returns correct map', () {
      final now = DateTime(2024, 1, 15, 10, 30);
      final bank = QuestionBank(
        id: 1,
        name: 'Test Bank',
        importTime: now,
        questionCount: 10,
      );

      final map = bank.toMap();

      expect(map['id'], 1);
      expect(map['name'], 'Test Bank');
      expect(map['import_time'], now.toIso8601String());
      expect(map['question_count'], 10);
    });

    test('fromMap creates correct instance', () {
      final now = DateTime(2024, 1, 15, 10, 30);
      final map = {
        'id': 2,
        'name': 'History Bank',
        'import_time': now.toIso8601String(),
        'question_count': 25,
      };

      final bank = QuestionBank.fromMap(map);

      expect(bank.id, 2);
      expect(bank.name, 'History Bank');
      expect(bank.importTime, now);
      expect(bank.questionCount, 25);
    });

    test('toMap and fromMap roundtrip preserves data', () {
      final original = QuestionBank(
        id: 5,
        name: 'Roundtrip Bank',
        importTime: DateTime(2024, 6, 1, 12, 0, 0),
        questionCount: 100,
      );

      final map = original.toMap();
      final restored = QuestionBank.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.importTime, original.importTime);
      expect(restored.questionCount, original.questionCount);
    });
  });
}
