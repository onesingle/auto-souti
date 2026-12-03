import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/question_bank.dart';
import '../models/question.dart';
import '../models/search_result.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'auto_souti.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            "ALTER TABLE questions ADD COLUMN extra_options TEXT NOT NULL DEFAULT '[]'",
          );
        }
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE question_bank (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        import_time DATETIME DEFAULT CURRENT_TIMESTAMP,
        question_count INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bank_id INTEGER NOT NULL,
        question TEXT NOT NULL,
        option_a TEXT,
        option_b TEXT,
        option_c TEXT,
        option_d TEXT,
        answer TEXT NOT NULL,
        extra_options TEXT NOT NULL DEFAULT '[]',
        FOREIGN KEY (bank_id) REFERENCES question_bank(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE search_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question TEXT NOT NULL,
        answer TEXT,
        source TEXT,
        search_time DATETIME DEFAULT CURRENT_TIMESTAMP,
        is_found BOOLEAN DEFAULT TRUE
      )
    ''');

    // 创建索引优化搜索性能
    await db
        .execute('CREATE INDEX idx_questions_question ON questions(question)');
    await db
        .execute('CREATE INDEX idx_questions_bank_id ON questions(bank_id)');
  }

  // 题库操作
  Future<int> insertQuestionBank(QuestionBank bank) async {
    final db = await database;
    return await db.insert('question_bank', bank.toMap());
  }

  Future<int> importQuestionBank(
    QuestionBank bank,
    List<Question> questions,
  ) async {
    if (bank.name.trim().isEmpty || questions.isEmpty) {
      throw ArgumentError('题库名称和题目不能为空');
    }
    if (questions.any((question) =>
        question.question.trim().isEmpty || question.answer.trim().isEmpty)) {
      throw ArgumentError('题目和答案不能为空');
    }
    final db = await database;
    return db.transaction((txn) async {
      final bankValues = bank.toMap()
        ..remove('id')
        ..['name'] = bank.name.trim()
        ..['question_count'] = questions.length;
      final bankId = await txn.insert('question_bank', bankValues);
      final batch = txn.batch();
      for (final question in questions) {
        final values = question.toMap()
          ..remove('id')
          ..['bank_id'] = bankId;
        batch.insert('questions', values);
      }
      await batch.commit(noResult: true);
      return bankId;
    });
  }

  Future<List<QuestionBank>> getAllQuestionBanks() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('question_bank');
    return List.generate(maps.length, (i) => QuestionBank.fromMap(maps[i]));
  }

  Future<void> deleteQuestionBank(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('questions', where: 'bank_id = ?', whereArgs: [id]);
      await txn.delete('question_bank', where: 'id = ?', whereArgs: [id]);
    });
  }

  // 题目操作
  Future<int> insertQuestion(Question question) async {
    final db = await database;
    return await db.insert('questions', question.toMap());
  }

  Future<void> insertQuestions(List<Question> questions) async {
    final db = await database;
    final batch = db.batch();
    for (var question in questions) {
      batch.insert('questions', question.toMap());
    }
    await batch.commit(noResult: true);
  }

  Future<void> updateQuestionBankCount(int bankId) async {
    final db = await database;
    final count = await db.rawQuery(
        'SELECT COUNT(*) as count FROM questions WHERE bank_id = ?', [bankId]);
    await db.update(
      'question_bank',
      {'question_count': count.first['count']},
      where: 'id = ?',
      whereArgs: [bankId],
    );
  }

  Future<List<Question>> searchQuestions(String query,
      {int limit = 10, int? bankId}) async {
    final db = await database;
    final escaped = query.replaceAll('%', '\\%').replaceAll('_', '\\_');
    final List<Map<String, dynamic>> maps = await db.query(
      'questions',
      where:
          "question LIKE ? ESCAPE '\\'${bankId == null ? '' : ' AND bank_id = ?'}",
      whereArgs: ['%$escaped%', if (bankId != null) bankId],
      limit: limit,
    );
    return List.generate(maps.length, (i) => Question.fromMap(maps[i]));
  }

  Future<List<Question>> getQuestionsByBankId(int bankId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'questions',
      where: 'bank_id = ?',
      whereArgs: [bankId],
    );
    return List.generate(maps.length, (i) => Question.fromMap(maps[i]));
  }

  // 搜索记录操作
  Future<int> insertSearchHistory(SearchResult result) async {
    final db = await database;
    return await db.insert('search_history', result.toMap());
  }

  Future<List<SearchResult>> getSearchHistory({int limit = 100}) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'search_history',
      orderBy: 'search_time DESC',
      limit: limit,
    );
    return List.generate(maps.length, (i) => SearchResult.fromMap(maps[i]));
  }

  Future<void> clearSearchHistory() async {
    final db = await database;
    await db.delete('search_history');
  }
}
