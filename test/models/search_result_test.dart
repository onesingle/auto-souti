import 'package:flutter_test/flutter_test.dart';
import 'package:auto_souti/models/search_result.dart';

void main() {
  group('SearchResult', () {
    test('creates instance with required fields', () {
      final now = DateTime.now();
      final result = SearchResult(
        question: 'What is 2+2?',
        searchTime: now,
      );

      expect(result.id, isNull);
      expect(result.question, 'What is 2+2?');
      expect(result.answer, isNull);
      expect(result.source, isNull);
      expect(result.searchTime, now);
      expect(result.isFound, true);
    });

    test('creates instance with all fields', () {
      final now = DateTime.now();
      final result = SearchResult(
        id: 1,
        question: 'Capital of France?',
        answer: 'Paris',
        source: 'Geography Bank',
        searchTime: now,
        isFound: false,
      );

      expect(result.id, 1);
      expect(result.question, 'Capital of France?');
      expect(result.answer, 'Paris');
      expect(result.source, 'Geography Bank');
      expect(result.searchTime, now);
      expect(result.isFound, false);
    });

    test('isFound defaults to true', () {
      final result = SearchResult(
        question: 'Test',
        searchTime: DateTime.now(),
      );

      expect(result.isFound, true);
    });

    test('toMap returns correct map', () {
      final now = DateTime(2024, 3, 20, 14, 45);
      final result = SearchResult(
        id: 5,
        question: 'What is H2O?',
        answer: 'Water',
        source: 'Chemistry Bank',
        searchTime: now,
        isFound: true,
      );

      final map = result.toMap();

      expect(map['id'], 5);
      expect(map['question'], 'What is H2O?');
      expect(map['answer'], 'Water');
      expect(map['source'], 'Chemistry Bank');
      expect(map['search_time'], now.toIso8601String());
      expect(map['is_found'], 1);
    });

    test('toMap converts isFound false to 0', () {
      final result = SearchResult(
        question: 'Unknown',
        searchTime: DateTime.now(),
        isFound: false,
      );

      final map = result.toMap();

      expect(map['is_found'], 0);
    });

    test('fromMap creates correct instance', () {
      final now = DateTime(2024, 3, 20, 14, 45);
      final map = {
        'id': 10,
        'question': 'What is CO2?',
        'answer': 'Carbon Dioxide',
        'source': 'Science Bank',
        'search_time': now.toIso8601String(),
        'is_found': 1,
      };

      final result = SearchResult.fromMap(map);

      expect(result.id, 10);
      expect(result.question, 'What is CO2?');
      expect(result.answer, 'Carbon Dioxide');
      expect(result.source, 'Science Bank');
      expect(result.searchTime, now);
      expect(result.isFound, true);
    });

    test('fromMap converts is_found 0 to false', () {
      final now = DateTime.now();
      final map = {
        'id': 11,
        'question': 'Unknown',
        'answer': null,
        'source': null,
        'search_time': now.toIso8601String(),
        'is_found': 0,
      };

      final result = SearchResult.fromMap(map);

      expect(result.isFound, false);
    });

    test('fromMap handles null answer and source', () {
      final now = DateTime.now();
      final map = {
        'id': 12,
        'question': 'Test question',
        'answer': null,
        'source': null,
        'search_time': now.toIso8601String(),
        'is_found': 1,
      };

      final result = SearchResult.fromMap(map);

      expect(result.answer, isNull);
      expect(result.source, isNull);
    });

    test('toMap and fromMap roundtrip preserves data', () {
      final original = SearchResult(
        id: 8,
        question: 'Roundtrip question?',
        answer: 'Roundtrip answer',
        source: 'Test Bank',
        searchTime: DateTime(2024, 7, 10, 9, 15, 30),
        isFound: true,
      );

      final map = original.toMap();
      final restored = SearchResult.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.question, original.question);
      expect(restored.answer, original.answer);
      expect(restored.source, original.source);
      expect(restored.searchTime, original.searchTime);
      expect(restored.isFound, original.isFound);
    });
  });
}
