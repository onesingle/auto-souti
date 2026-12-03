# 录屏搜题 App 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 开发一款 Android 手机应用，支持导入题库、录屏自动搜题、浮窗显示答案。

**Architecture:** 使用 Flutter 开发 UI 和业务逻辑，通过 Platform Channel 调用 Android 原生 API 实现录屏、OCR、浮窗功能。使用 SQLite 本地数据库存储题库和搜索记录。

**Tech Stack:** Flutter, Dart, Kotlin, Android MediaProjection, Google ML Kit, SQLite

---

## 阶段一：项目初始化和基础架构

### Task 1: 创建 Flutter 项目并配置基础依赖

**Files:**
- Create: `pubspec.yaml`
- Create: `lib/main.dart`
- Create: `android/app/build.gradle`

- [ ] **Step 1: 创建 Flutter 项目结构**

```bash
flutter create --org com.example --project-name auto_souti .
```

- [ ] **Step 2: 配置 pubspec.yaml 依赖**

```yaml
name: auto_souti
description: 录屏搜题 App
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  sqflite: ^2.3.0
  path_provider: ^2.1.0
  file_picker: ^6.1.0
  permission_handler: ^11.0.0
  shared_preferences: ^2.2.0
  csv: ^5.1.0
  excel: ^4.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0

flutter:
  uses-material-design: true
```

- [ ] **Step 3: 配置 Android 权限**

```xml
<!-- android/app/src/main/AndroidManifest.xml -->
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- 录屏权限 -->
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PROJECTION" />
    
    <!-- 浮窗权限 -->
    <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
    
    <!-- 存储权限 -->
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
    
    <!-- 网络权限 -->
    <uses-permission android:name="android.permission.INTERNET" />
    
    <application
        android:label="录屏搜题"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">
            <meta-data
                android:name="io.flutter.embedding.android.NormalTheme"
                android:resource="@style/NormalTheme" />
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
        
        <!-- 录屏服务 -->
        <service
            android:name=".services.ScreenCaptureService"
            android:foregroundServiceType="mediaProjection"
            android:exported="false" />
        
        <!-- 浮窗服务 -->
        <service
            android:name=".services.OverlayService"
            android:exported="false" />
        
        <meta-data
            android:name="flutterEmbedding"
            android:value="2" />
    </application>
</manifest>
```

- [ ] **Step 4: 运行项目验证配置**

```bash
flutter run
```

- [ ] **Step 5: 提交代码**

```bash
git add pubspec.yaml lib/main.dart android/app/src/main/AndroidManifest.xml
git commit -m "feat: initialize Flutter project with dependencies and permissions"
```

---

### Task 2: 创建数据模型

**Files:**
- Create: `lib/models/question_bank.dart`
- Create: `lib/models/question.dart`
- Create: `lib/models/search_result.dart`

- [ ] **Step 1: 创建题库模型**

```dart
// lib/models/question_bank.dart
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
```

- [ ] **Step 2: 创建题目模型**

```dart
// lib/models/question.dart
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
```

- [ ] **Step 3: 创建搜索结果模型**

```dart
// lib/models/search_result.dart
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
```

- [ ] **Step 4: 提交代码**

```bash
git add lib/models/
git commit -m "feat: add data models for question bank, question, and search result"
```

---

### Task 3: 创建数据库服务

**Files:**
- Create: `lib/services/database_service.dart`

- [ ] **Step 1: 创建数据库服务**

```dart
// lib/services/database_service.dart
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
      version: 1,
      onCreate: _onCreate,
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
    await db.execute(
      'CREATE INDEX idx_questions_question ON questions(question)'
    );
    await db.execute(
      'CREATE INDEX idx_questions_bank_id ON questions(bank_id)'
    );
  }

  // 题库操作
  Future<int> insertQuestionBank(QuestionBank bank) async {
    final db = await database;
    return await db.insert('question_bank', bank.toMap());
  }

  Future<List<QuestionBank>> getAllQuestionBanks() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('question_bank');
    return List.generate(maps.length, (i) => QuestionBank.fromMap(maps[i]));
  }

  Future<void> deleteQuestionBank(int id) async {
    final db = await database;
    await db.delete('questions', where: 'bank_id = ?', whereArgs: [id]);
    await db.delete('question_bank', where: 'id = ?', whereArgs: [id]);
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
      'SELECT COUNT(*) as count FROM questions WHERE bank_id = ?',
      [bankId]
    );
    await db.update(
      'question_bank',
      {'question_count': count.first['count']},
      where: 'id = ?',
      whereArgs: [bankId],
    );
  }

  Future<List<Question>> searchQuestions(String query, {int limit = 10}) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'questions',
      where: 'question LIKE ?',
      whereArgs: ['%$query%'],
      limit: limit,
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
```

- [ ] **Step 2: 提交代码**

```bash
git add lib/services/database_service.dart
git commit -m "feat: add database service with SQLite operations"
```

---

## 阶段二：题库管理功能

### Task 4: 创建文件导入服务

**Files:**
- Create: `lib/services/file_import_service.dart`

- [ ] **Step 1: 创建文件导入服务**

```dart
// lib/services/file_import_service.dart
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import '../models/question.dart';

class FileImportService {
  static final FileImportService _instance = FileImportService._internal();
  factory FileImportService() => _instance;
  FileImportService._internal();

  Future<List<Question>> importFromCsv(String filePath, int bankId) async {
    final file = File(filePath);
    final csvString = await file.readAsString();
    final List<List<dynamic>> csvTable = const CsvToListConverter().convert(csvString);
    
    List<Question> questions = [];
    
    // 跳过表头
    for (int i = 1; i < csvTable.length; i++) {
      final row = csvTable[i];
      if (row.length >= 6) {
        questions.add(Question(
          bankId: bankId,
          question: row[0].toString(),
          optionA: row[1].toString(),
          optionB: row[2].toString(),
          optionC: row[3].toString(),
          optionD: row[4].toString(),
          answer: row[5].toString(),
        ));
      }
    }
    
    return questions;
  }

  Future<List<Question>> importFromExcel(String filePath, int bankId) async {
    final file = File(filePath);
    final bytes = await file.readAsBytes();
    final excel = Excel.decodeBytes(bytes);
    
    List<Question> questions = [];
    
    for (var table in excel.tables.keys) {
      final sheet = excel.tables[table];
      if (sheet != null) {
        // 跳过表头
        for (int i = 1; i < sheet.maxRows; i++) {
          final row = sheet.row(i);
          if (row.length >= 6) {
            questions.add(Question(
              bankId: bankId,
              question: row[0]?.value.toString() ?? '',
              optionA: row[1]?.value.toString() ?? '',
              optionB: row[2]?.value.toString() ?? '',
              optionC: row[3]?.value.toString() ?? '',
              optionD: row[4]?.value.toString() ?? '',
              answer: row[5]?.value.toString() ?? '',
            ));
          }
        }
      }
    }
    
    return questions;
  }

  Future<String?> pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'csv'],
    );
    
    if (result != null) {
      return result.files.single.path;
    }
    return null;
  }
}
```

- [ ] **Step 2: 提交代码**

```bash
git add lib/services/file_import_service.dart
git commit -m "feat: add file import service for CSV and Excel"
```

---

### Task 5: 创建题库管理界面

**Files:**
- Create: `lib/screens/question_bank_screen.dart`
- Modify: `lib/main.dart`

- [ ] **Step 1: 创建题库管理界面**

```dart
// lib/screens/question_bank_screen.dart
import 'package:flutter/material.dart';
import '../models/question_bank.dart';
import '../services/database_service.dart';
import '../services/file_import_service.dart';

class QuestionBankScreen extends StatefulWidget {
  const QuestionBankScreen({super.key});

  @override
  State<QuestionBankScreen> createState() => _QuestionBankScreenState();
}

class _QuestionBankScreenState extends State<QuestionBankScreen> {
  final DatabaseService _dbService = DatabaseService();
  final FileImportService _fileService = FileImportService();
  List<QuestionBank> _questionBanks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadQuestionBanks();
  }

  Future<void> _loadQuestionBanks() async {
    setState(() => _isLoading = true);
    final banks = await _dbService.getAllQuestionBanks();
    setState(() {
      _questionBanks = banks;
      _isLoading = false;
    });
  }

  Future<void> _importQuestionBank() async {
    final filePath = await _fileService.pickFile();
    if (filePath == null) return;

    // 显示输入名称对话框
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(),
    );
    if (name == null || name.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      // 创建题库
      final bank = QuestionBank(
        name: name,
        importTime: DateTime.now(),
      );
      final bankId = await _dbService.insertQuestionBank(bank);

      // 导入题目
      List<Question> questions;
      if (filePath.endsWith('.csv')) {
        questions = await _fileService.importFromCsv(filePath, bankId);
      } else {
        questions = await _fileService.importFromExcel(filePath, bankId);
      }

      await _dbService.insertQuestions(questions);
      await _dbService.updateQuestionBankCount(bankId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('成功导入 ${questions.length} 道题目')),
        );
      }

      await _loadQuestionBanks();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导入失败: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteQuestionBank(QuestionBank bank) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除题库"${bank.name}"吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _dbService.deleteQuestionBank(bank.id!);
      await _loadQuestionBanks();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('题库管理'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _importQuestionBank,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _questionBanks.isEmpty
              ? const Center(child: Text('暂无题库，点击右上角导入'))
              : ListView.builder(
                  itemCount: _questionBanks.length,
                  itemBuilder: (context, index) {
                    final bank = _questionBanks[index];
                    return ListTile(
                      title: Text(bank.name),
                      subtitle: Text('${bank.questionCount} 道题目'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => _deleteQuestionBank(bank),
                      ),
                    );
                  },
                ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('题库名称'),
      content: TextField(
        controller: _controller,
        decoration: const InputDecoration(
          hintText: '请输入题库名称',
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('确定'),
        ),
      ],
    );
  }
}
```

- [ ] **Step 2: 更新 main.dart 添加导航**

```dart
// lib/main.dart
import 'package:flutter/material.dart';
import 'screens/question_bank_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '录屏搜题',
      theme: ThemeData(
        primarySwatch: Colors.green,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('录屏搜题'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const QuestionBankScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.library_books),
              label: const Text('题库管理'),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                // TODO: 实现录屏功能
              },
              icon: const Icon(Icons.screen_share),
              label: const Text('开始录屏'),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: 运行测试**

```bash
flutter run
```

- [ ] **Step 4: 提交代码**

```bash
git add lib/screens/question_bank_screen.dart lib/main.dart
git commit -m "feat: add question bank management screen with import functionality"
```

---

## 阶段三：搜索功能

### Task 6: 创建搜索服务

**Files:**
- Create: `lib/services/search_service.dart`

- [ ] **Step 1: 创建搜索服务**

```dart
// lib/services/search_service.dart
import '../models/question.dart';
import '../models/search_result.dart';
import 'database_service.dart';

class SearchService {
  static final SearchService _instance = SearchService._internal();
  factory SearchService() => _instance;
  SearchService._internal();

  final DatabaseService _dbService = DatabaseService();

  Future<SearchResult> search(String query) async {
    // 1. 精确匹配
    final exactResults = await _dbService.searchQuestions(query, limit: 1);
    if (exactResults.isNotEmpty) {
      final question = exactResults.first;
      final result = SearchResult(
        question: question.question,
        answer: question.answer,
        source: '本地题库',
        searchTime: DateTime.now(),
        isFound: true,
      );
      await _dbService.insertSearchHistory(result);
      return result;
    }

    // 2. 模糊匹配（去除标点和空格）
    final cleanedQuery = _cleanText(query);
    final fuzzyResults = await _dbService.searchQuestions(cleanedQuery, limit: 5);
    
    if (fuzzyResults.isNotEmpty) {
      // 找到最相似的结果
      Question? bestMatch;
      double bestScore = 0;

      for (var q in fuzzyResults) {
        final score = _calculateSimilarity(cleanedQuery, _cleanText(q.question));
        if (score > bestScore && score > 0.6) {
          bestScore = score;
          bestMatch = q;
        }
      }

      if (bestMatch != null) {
        final result = SearchResult(
          question: bestMatch.question,
          answer: bestMatch.answer,
          source: '本地题库 (相似度: ${(bestScore * 100).toStringAsFixed(0)}%)',
          searchTime: DateTime.now(),
          isFound: true,
        );
        await _dbService.insertSearchHistory(result);
        return result;
      }
    }

    // 3. 未找到结果
    final result = SearchResult(
      question: query,
      answer: null,
      source: null,
      searchTime: DateTime.now(),
      isFound: false,
    );
    await _dbService.insertSearchHistory(result);
    return result;
  }

  String _cleanText(String text) {
    // 去除标点、空格、数字
    return text.replaceAll(RegExp(r'[^一-龥a-zA-Z]'), '');
  }

  double _calculateSimilarity(String s1, String s2) {
    if (s1.isEmpty || s2.isEmpty) return 0;
    
    // 简单的相似度计算：共同字符数 / 较长字符串长度
    int commonCount = 0;
    for (int i = 0; i < s1.length; i++) {
      if (s2.contains(s1[i])) {
        commonCount++;
      }
    }
    
    return commonCount / (s1.length > s2.length ? s1.length : s2.length);
  }

  Future<List<SearchResult>> getSearchHistory() async {
    return await _dbService.getSearchHistory();
  }

  Future<void> clearSearchHistory() async {
    await _dbService.clearSearchHistory();
  }
}
```

- [ ] **Step 2: 提交代码**

```bash
git add lib/services/search_service.dart
git commit -m "feat: add search service with fuzzy matching"
```

---

### Task 7: 创建搜索结果界面

**Files:**
- Create: `lib/screens/search_result_screen.dart`

- [ ] **Step 1: 创建搜索结果界面**

```dart
// lib/screens/search_result_screen.dart
import 'package:flutter/material.dart';
import '../models/search_result.dart';
import '../services/search_service.dart';

class SearchResultScreen extends StatefulWidget {
  const SearchResultScreen({super.key});

  @override
  State<SearchResultScreen> createState() => _SearchResultScreenState();
}

class _SearchResultScreenState extends State<SearchResultScreen> {
  final SearchService _searchService = SearchService();
  final TextEditingController _controller = TextEditingController();
  SearchResult? _result;
  bool _isSearching = false;

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty) return;

    setState(() => _isSearching = true);

    try {
      final result = await _searchService.search(query);
      setState(() => _result = result);
    } finally {
      setState(() => _isSearching = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('搜题测试'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                labelText: '输入题目',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _search,
                ),
              ),
              onSubmitted: (_) => _search(),
            ),
            const SizedBox(height: 20),
            if (_isSearching)
              const Center(child: CircularProgressIndicator())
            else if (_result != null)
              _buildResultCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '题目: ${_result!.question}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (_result!.isFound) ...[
              Text(
                '答案: ${_result!.answer}',
                style: const TextStyle(
                  color: Colors.green,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '来源: ${_result!.source}',
                style: const TextStyle(color: Colors.grey),
              ),
            ] else
              const Text(
                '未找到答案',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 18,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: 更新 main.dart 添加搜索入口**

```dart
// lib/main.dart (部分更新)
import 'screens/search_result_screen.dart';

// 在 HomeScreen 的 children 中添加:
ElevatedButton.icon(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SearchResultScreen(),
      ),
    );
  },
  icon: const Icon(Icons.search),
  label: const Text('搜题测试'),
),
```

- [ ] **Step 3: 运行测试搜索功能**

```bash
flutter run
```

- [ ] **Step 4: 提交代码**

```bash
git add lib/screens/search_result_screen.dart lib/main.dart
git commit -m "feat: add search result screen with test functionality"
```

---

## 阶段四：Android 原生功能

### Task 8: 实现录屏服务 (Android 原生)

**Files:**
- Create: `android/app/src/main/kotlin/com/example/auto_souti/services/ScreenCaptureService.kt`
- Create: `android/app/src/main/kotlin/com/example/auto_souti/utils/OcrHelper.kt`

- [ ] **Step 1: 创建 OCR 辅助类**

```kotlin
// android/app/src/main/kotlin/com/example/auto_souti/utils/OcrHelper.kt
package com.example.auto_souti.utils

import android.graphics.Bitmap
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions

class OcrHelper {
    private val recognizer = TextRecognition.getClient(ChineseTextRecognizerOptions.Builder().build())

    fun recognizeText(bitmap: Bitmap, callback: (String) -> Unit) {
        val image = InputImage.fromBitmap(bitmap, 0)
        recognizer.process(image)
            .addOnSuccessListener { visionText ->
                callback(visionText.text)
            }
            .addOnFailureListener { e ->
                callback("")
            }
    }
}
```

- [ ] **Step 2: 创建录屏服务**

```kotlin
// android/app/src/main/kotlin/com/example/auto_souti/services/ScreenCaptureService.kt
package com.example.auto_souti.services

import android.app.*
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.Image
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.IBinder
import android.util.DisplayMetrics
import android.view.WindowManager
import com.example.auto_souti.utils.OcrHelper
import java.util.Timer
import java.util.TimerTask

class ScreenCaptureService : Service() {
    private var mediaProjection: MediaProjection? = null
    private var virtualDisplay: VirtualDisplay? = null
    private var imageReader: ImageReader? = null
    private var timer: Timer? = null
    private val ocrHelper = OcrHelper()
    
    private var screenWidth = 1080
    private var screenHeight = 1920
    private var screenDensity = 1

    companion object {
        const val CHANNEL_ID = "screen_capture_channel"
        const val NOTIFICATION_ID = 1
        const val ACTION_START = "com.example.auto_souti.START"
        const val ACTION_STOP = "com.example.auto_souti.STOP"
        const val EXTRA_RESULT_CODE = "result_code"
        const val EXTRA_RESULT_DATA = "result_data"
        
        var instance: ScreenCaptureService? = null
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        getScreenMetrics()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> {
                val resultCode = intent.getIntExtra(EXTRA_RESULT_CODE, Activity.RESULT_CANCELED)
                val resultData = intent.getParcelableExtra<Intent>(EXTRA_RESULT_DATA)
                if (resultData != null) {
                    startCapture(resultCode, resultData)
                }
            }
            ACTION_STOP -> {
                stopCapture()
            }
        }
        return START_STICKY
    }

    private fun getScreenMetrics() {
        val windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val metrics = DisplayMetrics()
        @Suppress("DEPRECATION")
        windowManager.defaultDisplay.getRealMetrics(metrics)
        screenWidth = metrics.widthPixels
        screenHeight = metrics.heightPixels
        screenDensity = metrics.densityDpi
    }

    private fun startCapture(resultCode: Int, resultData: Intent) {
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, createNotification())

        val projectionManager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        mediaProjection = projectionManager.getMediaProjection(resultCode, resultData)

        imageReader = ImageReader.newInstance(screenWidth, screenHeight, PixelFormat.RGBA_8888, 2)
        
        virtualDisplay = mediaProjection?.createVirtualDisplay(
            "ScreenCapture",
            screenWidth,
            screenHeight,
            screenDensity,
            DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
            imageReader!!.surface,
            null,
            null
        )

        startCaptureTimer()
    }

    private fun startCaptureTimer() {
        timer = Timer()
        timer?.scheduleAtFixedRate(object : TimerTask() {
            override fun run() {
                captureAndRecognize()
            }
        }, 0, 1000) // 每秒捕获一帧
    }

    private fun captureAndRecognize() {
        val image: Image? = imageReader?.acquireLatestImage()
        if (image != null) {
            val bitmap = imageToBitmap(image)
            image.close()
            
            if (bitmap != null) {
                ocrHelper.recognizeText(bitmap) { text ->
                    if (text.isNotEmpty()) {
                        // 通过回调或事件总线发送识别结果到 Flutter
                        sendOcrResult(text)
                    }
                    bitmap.recycle()
                }
            }
        }
    }

    private fun imageToBitmap(image: Image): Bitmap? {
        val planes = image.planes
        val buffer = planes[0].buffer
        val pixelStride = planes[0].pixelStride
        val rowStride = planes[0].rowStride
        val rowPadding = rowStride - pixelStride * screenWidth
        
        val bitmap = Bitmap.createBitmap(
            screenWidth + rowPadding / pixelStride,
            screenHeight,
            Bitmap.Config.ARGB_8888
        )
        bitmap.copyPixelsFromBuffer(buffer)
        
        return Bitmap.createBitmap(bitmap, 0, 0, screenWidth, screenHeight)
    }

    private fun sendOcrResult(text: String) {
        // 通过 FlutterMethodChannel 发送结果到 Flutter
        // 这里需要在 MainActivity 中实现
    }

    private fun stopCapture() {
        timer?.cancel()
        timer = null
        virtualDisplay?.release()
        virtualDisplay = null
        imageReader?.close()
        imageReader = null
        mediaProjection?.stop()
        mediaProjection = null
        stopForeground(true)
        stopSelf()
    }

    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID,
            "录屏服务",
            NotificationManager.IMPORTANCE_LOW
        )
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(channel)
    }

    private fun createNotification(): Notification {
        val stopIntent = Intent(this, ScreenCaptureService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPendingIntent = PendingIntent.getService(
            this, 0, stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return Notification.Builder(this, CHANNEL_ID)
            .setContentTitle("录屏搜题")
            .setContentText("正在录屏搜题...")
            .setSmallIcon(android.R.drawable.ic_media_play)
            .addAction(Notification.Action.Builder(
                null,
                "停止",
                stopPendingIntent
            ).build())
            .build()
    }

    override fun onDestroy() {
        super.onDestroy()
        stopCapture()
        instance = null
    }
}
```

- [ ] **Step 3: 提交代码**

```bash
git add android/app/src/main/kotlin/com/example/auto_souti/services/
git add android/app/src/main/kotlin/com/example/auto_souti/utils/
git commit -m "feat: add screen capture service with OCR recognition"
```

---

### Task 9: 创建浮窗服务 (Android 原生)

**Files:**
- Create: `android/app/src/main/kotlin/com/example/auto_souti/services/OverlayService.kt`

- [ ] **Step 1: 创建浮窗服务**

```kotlin
// android/app/src/main/kotlin/com/example/auto_souti/services/OverlayService.kt
package com.example.auto_souti.services

import android.annotation.SuppressLint
import android.app.Service
import android.content.Intent
import android.graphics.PixelFormat
import android.os.IBinder
import android.view.*
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import com.example.auto_souti.R

class OverlayService : Service() {
    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var isExpanded = false

    companion object {
        var instance: OverlayService? = null
        
        // 存储浮窗位置和大小
        var overlayX = 0
        var overlayY = 100
        var overlayWidth = WindowManager.LayoutParams.WRAP_CONTENT
        var overlayHeight = WindowManager.LayoutParams.WRAP_CONTENT
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        createOverlay()
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun createOverlay() {
        val inflater = LayoutInflater.from(this)
        overlayView = inflater.inflate(R.layout.overlay_layout, null)

        val params = WindowManager.LayoutParams(
            overlayWidth,
            overlayHeight,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = overlayX
            y = overlayY
        }

        // 设置拖拽功能
        var initialX = 0
        var initialY = 0
        var initialTouchX = 0f
        var initialTouchY = 0f

        overlayView?.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    initialX = params.x
                    initialY = params.y
                    initialTouchX = event.rawX
                    initialTouchY = event.rawY
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    params.x = initialX + (event.rawX - initialTouchX).toInt()
                    params.y = initialY + (event.rawY - initialTouchY).toInt()
                    windowManager?.updateViewLayout(overlayView, params)
                    overlayX = params.x
                    overlayY = params.y
                    true
                }
                else -> false
            }
        }

        // 设置展开/收起功能
        val expandButton = overlayView?.findViewById<Button>(R.id.expand_button)
        expandButton?.setOnClickListener {
            toggleExpand()
        }

        // 设置关闭功能
        val closeButton = overlayView?.findViewById<Button>(R.id.close_button)
        closeButton?.setOnClickListener {
            stopSelf()
        }

        windowManager?.addView(overlayView, params)
    }

    private fun toggleExpand() {
        isExpanded = !isExpanded
        val contentLayout = overlayView?.findViewById<LinearLayout>(R.id.content_layout)
        contentLayout?.visibility = if (isExpanded) View.VISIBLE else View.GONE
    }

    fun updateContent(question: String, answer: String, source: String) {
        overlayView?.post {
            val questionText = overlayView?.findViewById<TextView>(R.id.question_text)
            val answerText = overlayView?.findViewById<TextView>(R.id.answer_text)
            val sourceText = overlayView?.findViewById<TextView>(R.id.source_text)
            
            questionText?.text = "题目: $question"
            answerText?.text = "答案: $answer"
            sourceText?.text = "来源: $source"
            
            if (!isExpanded) {
                toggleExpand()
            }
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        windowManager?.removeView(overlayView)
        instance = null
    }
}
```

- [ ] **Step 2: 创建浮窗布局文件**

```xml
<!-- android/app/src/main/res/layout/overlay_layout.xml -->
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="wrap_content"
    android:layout_height="wrap_content"
    android:orientation="vertical"
    android:background="@android:color/white"
    android:padding="8dp"
    android:elevation="4dp">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:gravity="center_vertical">

        <Button
            android:id="@+id/expand_button"
            android:layout_width="40dp"
            android:layout_height="40dp"
            android:text="📚"
            android:textSize="20sp"
            android:background="@android:color/transparent" />

        <View
            android:layout_width="0dp"
            android:layout_height="0dp"
            android:layout_weight="1" />

        <Button
            android:id="@+id/close_button"
            android:layout_width="30dp"
            android:layout_height="30dp"
            android:text="✕"
            android:textSize="16sp"
            android:background="@android:color/transparent" />
    </LinearLayout>

    <LinearLayout
        android:id="@+id/content_layout"
        android:layout_width="250dp"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:visibility="gone"
        android:padding="8dp">

        <TextView
            android:id="@+id/question_text"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="题目: "
            android:textSize="14sp"
            android:textColor="@android:color/black"
            android:background="#F5F5F5"
            android:padding="8dp"
            android:layout_marginBottom="4dp" />

        <TextView
            android:id="@+id/answer_text"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="答案: "
            android:textSize="16sp"
            android:textColor="#4CAF50"
            android:textStyle="bold"
            android:background="#E8F5E9"
            android:padding="8dp"
            android:layout_marginBottom="4dp" />

        <TextView
            android:id="@+id/source_text"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="来源: "
            android:textSize="12sp"
            android:textColor="#999999"
            android:gravity="center" />
    </LinearLayout>
</LinearLayout>
```

- [ ] **Step 3: 提交代码**

```bash
git add android/app/src/main/kotlin/com/example/auto_souti/services/OverlayService.kt
git add android/app/src/main/res/layout/overlay_layout.xml
git commit -m "feat: add overlay service for floating window"
```

---

### Task 10: 实现 Platform Channel 通信

**Files:**
- Create: `lib/services/platform_channel_service.dart`
- Modify: `android/app/src/main/kotlin/com/example/auto_souti/MainActivity.kt`

- [ ] **Step 1: 创建 Flutter Platform Channel 服务**

```dart
// lib/services/platform_channel_service.dart
import 'package:flutter/services.dart';

class PlatformChannelService {
  static final PlatformChannelService _instance = PlatformChannelService._internal();
  factory PlatformChannelService() => _instance;
  PlatformChannelService._internal();

  static const MethodChannel _channel = MethodChannel('com.example.auto_souti/channel');
  static const EventChannel _eventChannel = EventChannel('com.example.auto_souti/ocr_events');

  // 回调函数
  Function(String)? onOcrResult;

  void initialize() {
    _eventChannel.receiveBroadcastStream().listen((event) {
      if (event is String) {
        onOcrResult?.call(event);
      }
    });
  }

  Future<bool> startScreenCapture(int resultCode, dynamic resultData) async {
    try {
      final result = await _channel.invokeMethod('startScreenCapture', {
        'resultCode': resultCode,
        'resultData': resultData,
      });
      return result == true;
    } catch (e) {
      return false;
    }
  }

  Future<void> stopScreenCapture() async {
    await _channel.invokeMethod('stopScreenCapture');
  }

  Future<void> showOverlay() async {
    await _channel.invokeMethod('showOverlay');
  }

  Future<void> hideOverlay() async {
    await _channel.invokeMethod('hideOverlay');
  }

  Future<void> updateOverlayContent(String question, String answer, String source) async {
    await _channel.invokeMethod('updateOverlayContent', {
      'question': question,
      'answer': answer,
      'source': source,
    });
  }

  Future<bool> checkOverlayPermission() async {
    final result = await _channel.invokeMethod('checkOverlayPermission');
    return result == true;
  }

  Future<void> requestOverlayPermission() async {
    await _channel.invokeMethod('requestOverlayPermission');
  }
}
```

- [ ] **Step 2: 更新 MainActivity 实现 Platform Channel**

```kotlin
// android/app/src/main/kotlin/com/example/auto_souti/MainActivity.kt
package com.example.auto_souti

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import com.example.auto_souti.services.OverlayService
import com.example.auto_souti.services.ScreenCaptureService

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.auto_souti/channel"
    private val EVENT_CHANNEL = "com.example.auto_souti/ocr_events"
    private val OVERLAY_PERMISSION_REQUEST_CODE = 1001
    private var eventSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Method Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startScreenCapture" -> {
                    val resultCode = call.argument<Int>("resultCode") ?: Activity.RESULT_CANCELED
                    val resultData = call.argument<Intent>("resultData")
                    if (resultData != null) {
                        startScreenCaptureService(resultCode, resultData)
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "stopScreenCapture" -> {
                    stopScreenCaptureService()
                    result.success(null)
                }
                "showOverlay" -> {
                    showOverlayService()
                    result.success(null)
                }
                "hideOverlay" -> {
                    hideOverlayService()
                    result.success(null)
                }
                "updateOverlayContent" -> {
                    val question = call.argument<String>("question") ?: ""
                    val answer = call.argument<String>("answer") ?: ""
                    val source = call.argument<String>("source") ?: ""
                    updateOverlayContent(question, answer, source)
                    result.success(null)
                }
                "checkOverlayPermission" -> {
                    result.success(checkOverlayPermission())
                }
                "requestOverlayPermission" -> {
                    requestOverlayPermission()
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        // Event Channel
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            }
        )
    }

    private fun startScreenCaptureService(resultCode: Int, resultData: Intent) {
        val serviceIntent = Intent(this, ScreenCaptureService::class.java).apply {
            action = ScreenCaptureService.ACTION_START
            putExtra(ScreenCaptureService.EXTRA_RESULT_CODE, resultCode)
            putExtra(ScreenCaptureService.EXTRA_RESULT_DATA, resultData)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(serviceIntent)
        } else {
            startService(serviceIntent)
        }
    }

    private fun stopScreenCaptureService() {
        val serviceIntent = Intent(this, ScreenCaptureService::class.java).apply {
            action = ScreenCaptureService.ACTION_STOP
        }
        startService(serviceIntent)
    }

    private fun showOverlayService() {
        if (checkOverlayPermission()) {
            val serviceIntent = Intent(this, OverlayService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(serviceIntent)
            } else {
                startService(serviceIntent)
            }
        } else {
            requestOverlayPermission()
        }
    }

    private fun hideOverlayService() {
        val serviceIntent = Intent(this, OverlayService::class.java)
        stopService(serviceIntent)
    }

    private fun updateOverlayContent(question: String, answer: String, source: String) {
        OverlayService.instance?.updateContent(question, answer, source)
    }

    private fun checkOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun requestOverlayPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName")
            )
            startActivityForResult(intent, OVERLAY_PERMISSION_REQUEST_CODE)
        }
    }

    fun sendOcrResult(text: String) {
        runOnUiThread {
            eventSink?.success(text)
        }
    }
}
```

- [ ] **Step 3: 提交代码**

```bash
git add lib/services/platform_channel_service.dart
git add android/app/src/main/kotlin/com/example/auto_souti/MainActivity.kt
git commit -m "feat: implement platform channel for native services"
```

---

## 阶段五：集成和测试

### Task 11: 创建录屏搜题主界面

**Files:**
- Create: `lib/screens/capture_screen.dart`
- Modify: `lib/main.dart`

- [ ] **Step 1: 创建录屏搜题界面**

```dart
// lib/screens/capture_screen.dart
import 'package:flutter/material.dart';
import '../services/platform_channel_service.dart';
import '../services/search_service.dart';

class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  final PlatformChannelService _platformService = PlatformChannelService();
  final SearchService _searchService = SearchService();
  bool _isCapturing = false;
  String _lastOcrText = '';
  String _lastAnswer = '';

  @override
  void initState() {
    super.initState();
    _platformService.initialize();
    _platformService.onOcrResult = _onOcrResult;
  }

  void _onOcrResult(String text) async {
    if (text == _lastOcrText) return; // 去重处理
    _lastOcrText = text;

    // 搜索答案
    final result = await _searchService.search(text);
    if (result.isFound && mounted) {
      setState(() {
        _lastAnswer = result.answer ?? '';
      });

      // 更新浮窗内容
      await _platformService.updateOverlayContent(
        result.question,
        result.answer ?? '未找到答案',
        result.source ?? '',
      );
    }
  }

  Future<void> _toggleCapture() async {
    if (_isCapturing) {
      await _platformService.stopScreenCapture();
      await _platformService.hideOverlay();
      setState(() {
        _isCapturing = false;
        _lastOcrText = '';
        _lastAnswer = '';
      });
    } else {
      // 检查浮窗权限
      final hasPermission = await _platformService.checkOverlayPermission();
      if (!hasPermission) {
        await _platformService.requestOverlayPermission();
        return;
      }

      // 启动录屏（需要先获取 MediaProjection 权限）
      // 这里简化处理，实际需要调用 Android 的权限请求
      await _platformService.showOverlay();
      setState(() => _isCapturing = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('录屏搜题'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isCapturing ? Icons.stop : Icons.play_arrow,
              size: 100,
              color: _isCapturing ? Colors.red : Colors.green,
            ),
            const SizedBox(height: 20),
            Text(
              _isCapturing ? '正在录屏搜题...' : '点击开始录屏搜题',
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: _toggleCapture,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isCapturing ? Colors.red : Colors.green,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
              ),
              child: Text(
                _isCapturing ? '停止录屏' : '开始录屏',
                style: const TextStyle(fontSize: 18, color: Colors.white),
              ),
            ),
            if (_lastAnswer.isNotEmpty) ...[
              const SizedBox(height: 40),
              Card(
                margin: const EdgeInsets.all(20),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text(
                        '最新搜索结果',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '题目: $_lastOcrText',
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '答案: $_lastAnswer',
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: 更新 main.dart 添加录屏入口**

```dart
// lib/main.dart (部分更新)
import 'screens/capture_screen.dart';

// 在 HomeScreen 的 children 中添加:
ElevatedButton.icon(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CaptureScreen(),
      ),
    );
  },
  icon: const Icon(Icons.screen_share),
  label: const Text('录屏搜题'),
),
```

- [ ] **Step 3: 运行完整测试**

```bash
flutter run
```

- [ ] **Step 4: 提交代码**

```bash
git add lib/screens/capture_screen.dart lib/main.dart
git commit -m "feat: add capture screen with integrated search functionality"
```

---

### Task 12: 创建设置页面

**Files:**
- Create: `lib/screens/settings_screen.dart`

- [ ] **Step 1: 创建设置页面**

```dart
// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // 录屏设置
  double _captureFrequency = 1.0; // 秒
  String _captureRegion = '全屏';
  bool _autoStartCapture = false;

  // 浮窗设置
  String _overlaySize = '中等';
  double _overlayOpacity = 0.8;
  bool _rememberPosition = true;

  // 搜索设置
  String _matchMode = '智能匹配';
  bool _enableOnlineSearch = false;
  bool _showSimilarQuestions = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _captureFrequency = prefs.getDouble('captureFrequency') ?? 1.0;
      _captureRegion = prefs.getString('captureRegion') ?? '全屏';
      _autoStartCapture = prefs.getBool('autoStartCapture') ?? false;
      _overlaySize = prefs.getString('overlaySize') ?? '中等';
      _overlayOpacity = prefs.getDouble('overlayOpacity') ?? 0.8;
      _rememberPosition = prefs.getBool('rememberPosition') ?? true;
      _matchMode = prefs.getString('matchMode') ?? '智能匹配';
      _enableOnlineSearch = prefs.getBool('enableOnlineSearch') ?? false;
      _showSimilarQuestions = prefs.getBool('showSimilarQuestions') ?? true;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('captureFrequency', _captureFrequency);
    await prefs.setString('captureRegion', _captureRegion);
    await prefs.setBool('autoStartCapture', _autoStartCapture);
    await prefs.setString('overlaySize', _overlaySize);
    await prefs.setDouble('overlayOpacity', _overlayOpacity);
    await prefs.setBool('rememberPosition', _rememberPosition);
    await prefs.setString('matchMode', _matchMode);
    await prefs.setBool('enableOnlineSearch', _enableOnlineSearch);
    await prefs.setBool('showSimilarQuestions', _showSimilarQuestions);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
      ),
      body: ListView(
        children: [
          // 录屏设置
          _buildSectionHeader('录屏设置'),
          _buildSliderTile(
            '截图频率',
            '${_captureFrequency.toStringAsFixed(1)} 秒',
            _captureFrequency,
            0.5,
            2.0,
            (value) {
              setState(() => _captureFrequency = value);
              _saveSettings();
            },
          ),
          _buildDropdownTile(
            '识别区域',
            _captureRegion,
            ['全屏', '指定区域'],
            (value) {
              setState(() => _captureRegion = value!);
              _saveSettings();
            },
          ),
          _buildSwitchTile(
            '自动开始录屏',
            _autoStartCapture,
            (value) {
              setState(() => _autoStartCapture = value);
              _saveSettings();
            },
          ),

          // 浮窗设置
          _buildSectionHeader('浮窗设置'),
          _buildDropdownTile(
            '默认大小',
            _overlaySize,
            ['小', '中等', '大'],
            (value) {
              setState(() => _overlaySize = value!);
              _saveSettings();
            },
          ),
          _buildSliderTile(
            '透明度',
            '${(_overlayOpacity * 100).toInt()}%',
            _overlayOpacity,
            0.0,
            1.0,
            (value) {
              setState(() => _overlayOpacity = value);
              _saveSettings();
            },
          ),
          _buildSwitchTile(
            '记住位置和大小',
            _rememberPosition,
            (value) {
              setState(() => _rememberPosition = value);
              _saveSettings();
            },
          ),

          // 搜索设置
          _buildSectionHeader('搜索设置'),
          _buildDropdownTile(
            '匹配模式',
            _matchMode,
            ['精确匹配', '模糊匹配', '智能匹配'],
            (value) {
              setState(() => _matchMode = value!);
              _saveSettings();
            },
          ),
          _buildSwitchTile(
            '联网搜索',
            _enableOnlineSearch,
            (value) {
              setState(() => _enableOnlineSearch = value);
              _saveSettings();
            },
          ),
          _buildSwitchTile(
            '显示相似题目',
            _showSimilarQuestions,
            (value) {
              setState(() => _showSimilarQuestions = value);
              _saveSettings();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.green,
        ),
      ),
    );
  }

  Widget _buildSwitchTile(String title, bool value, ValueChanged<bool> onChanged) {
    return ListTile(
      title: Text(title),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildDropdownTile(
    String title,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return ListTile(
      title: Text(title),
      trailing: DropdownButton<String>(
        value: value,
        items: items.map((item) {
          return DropdownMenuItem(
            value: item,
            child: Text(item),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildSliderTile(
    String title,
    String subtitle,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return ListTile(
      title: Text(title),
      subtitle: Slider(
        value: value,
        min: min,
        max: max,
        onChanged: onChanged,
      ),
      trailing: Text(subtitle),
    );
  }
}
```

- [ ] **Step 2: 更新 main.dart 添加设置入口**

```dart
// lib/main.dart (部分更新)
import 'screens/settings_screen.dart';

// 在 HomeScreen 的 children 中添加:
ElevatedButton.icon(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SettingsScreen(),
      ),
    );
  },
  icon: const Icon(Icons.settings),
  label: const Text('设置'),
),
```

- [ ] **Step 3: 运行测试**

```bash
flutter run
```

- [ ] **Step 4: 提交代码**

```bash
git add lib/screens/settings_screen.dart lib/main.dart
git commit -m "feat: add settings screen with configuration options"
```

---

### Task 13: 创建搜题历史界面

**Files:**
- Create: `lib/screens/search_history_screen.dart`

- [ ] **Step 1: 创建搜题历史界面**

```dart
// lib/screens/search_history_screen.dart
import 'package:flutter/material.dart';
import '../models/search_result.dart';
import '../services/search_service.dart';

class SearchHistoryScreen extends StatefulWidget {
  const SearchHistoryScreen({super.key});

  @override
  State<SearchHistoryScreen> createState() => _SearchHistoryScreenState();
}

class _SearchHistoryScreenState extends State<SearchHistoryScreen> {
  final SearchService _searchService = SearchService();
  List<SearchResult> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final history = await _searchService.getSearchHistory();
    setState(() {
      _history = history;
      _isLoading = false;
    });
  }

  Future<void> _clearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认清空'),
        content: const Text('确定要清空所有搜题记录吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _searchService.clearSearchHistory();
      await _loadHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('搜题记录'),
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: _clearHistory,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
              ? const Center(child: Text('暂无搜题记录'))
              : ListView.builder(
                  itemCount: _history.length,
                  itemBuilder: (context, index) {
                    final record = _history[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: ListTile(
                        title: Text(
                          record.question,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (record.isFound)
                              Text(
                                '答案: ${record.answer}',
                                style: const TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            else
                              const Text(
                                '未找到答案',
                                style: TextStyle(color: Colors.red),
                              ),
                            if (record.source != null)
                              Text(
                                '来源: ${record.source}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                          ],
                        ),
                        trailing: Text(
                          '${record.searchTime.hour}:${record.searchTime.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
```

- [ ] **Step 2: 更新 main.dart 添加历史入口**

```dart
// lib/main.dart (部分更新)
import 'screens/search_history_screen.dart';

// 在 HomeScreen 的 children 中添加:
ElevatedButton.icon(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SearchHistoryScreen(),
      ),
    );
  },
  icon: const Icon(Icons.history),
  label: const Text('搜题记录'),
),
```

- [ ] **Step 3: 运行测试**

```bash
flutter run
```

- [ ] **Step 4: 提交代码**

```bash
git add lib/screens/search_history_screen.dart lib/main.dart
git commit -m "feat: add search history screen"
```

---

## 阶段六：完善和优化

### Task 14: 更新 Android 依赖配置

**Files:**
- Modify: `android/app/build.gradle`

- [ ] **Step 1: 更新 build.gradle 添加 ML Kit 依赖**

```gradle
// android/app/build.gradle
plugins {
    id "com.android.application"
    id "kotlin-android"
    id "dev.flutter.flutter-gradle-plugin"
}

def localProperties = new Properties()
def localPropertiesFile = rootProject.file('local.properties')
if (localPropertiesFile.exists()) {
    localPropertiesFile.withReader('UTF-8') { reader ->
        localProperties.load(reader)
    }
}

def flutterVersionCode = localProperties.getProperty('flutter.versionCode')
if (flutterVersionCode == null) {
    flutterVersionCode = '1'
}

def flutterVersionName = localProperties.getProperty('flutter.versionName')
if (flutterVersionName == null) {
    flutterVersionName = '1.0'
}

android {
    namespace "com.example.auto_souti"
    compileSdk flutter.compileSdkVersion
    ndkVersion flutter.ndkVersion

    compileOptions {
        sourceCompatibility JavaVersion.VERSION_1_8
        targetCompatibility JavaVersion.VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = '1.8'
    }

    sourceSets {
        main.java.srcDirs += 'src/main/kotlin'
    }

    defaultConfig {
        applicationId "com.example.auto_souti"
        minSdkVersion 21
        targetSdkVersion flutter.targetSdkVersion
        versionCode flutterVersionCode.toInteger()
        versionName flutterVersionName
        multiDexEnabled true
    }

    buildTypes {
        release {
            signingConfig signingConfigs.debug
        }
    }
}

flutter {
    source '../..'
}

dependencies {
    implementation 'com.google.mlkit:text-recognition:16.0.0'
    implementation 'com.google.mlkit:text-recognition-chinese:16.0.0'
    implementation 'org.apache.poi:poi:5.2.5'
    implementation 'org.apache.poi:poi-ooxml:5.2.5'
    implementation 'androidx.multidex:multidex:2.0.1'
}
```

- [ ] **Step 2: 运行 Gradle 同步**

```bash
cd android && ./gradlew clean && cd ..
flutter clean
flutter pub get
```

- [ ] **Step 3: 提交代码**

```bash
git add android/app/build.gradle
git commit -m "feat: add ML Kit and Apache POI dependencies"
```

---

### Task 15: 完整功能测试

- [ ] **Step 1: 运行完整应用**

```bash
flutter run
```

- [ ] **Step 2: 测试题库导入功能**
  - 准备一个 CSV 或 Excel 文件
  - 导入题库
  - 验证题目数量

- [ ] **Step 3: 测试搜索功能**
  - 手动输入题目进行搜索
  - 验证搜索结果

- [ ] **Step 4: 测试录屏功能**
  - 点击开始录屏
  - 验证浮窗显示
  - 验证 OCR 识别

- [ ] **Step 5: 测试设置功能**
  - 修改各项设置
  - 验证设置保存

- [ ] **Step 6: 提交最终代码**

```bash
git add .
git commit -m "feat: complete all core functionality"
```

---

## 计划完成

**Plan complete and saved to `docs/superpowers/plans/2026-05-24-soutu-app-implementation.md`. Two execution options:**

**1. Subagent-Driven (recommended)** - I dispatch a fresh subagent per task, review between tasks, fast iteration

**2. Inline Execution** - Execute tasks in this session using executing-plans, batch execution with checkpoints

**Which approach?**
