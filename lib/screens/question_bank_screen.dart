import 'package:flutter/material.dart';
import '../models/question_bank.dart';
import '../models/question.dart';
import '../services/database_service.dart';
import '../services/file_import_service.dart';
import 'question_detail_screen.dart';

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
    try {
      final banks = await _dbService.getAllQuestionBanks();
      setState(() {
        _questionBanks = banks;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载题库失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _importQuestionBank() async {
    final filePath = await _fileService.pickFile();
    if (filePath == null) return;

    // 显示输入名称对话框
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _NameDialog(),
    );
    if (name == null || name.trim().isEmpty) return;
    final trimmedName = name.trim();

    setState(() => _isLoading = true);

    try {
      // 创建题库
      final bank = QuestionBank(
        name: trimmedName,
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
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导入失败: $e')),
        );
      }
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
      if (bank.id == null) return;
      try {
        await _dbService.deleteQuestionBank(bank.id!);
        await _loadQuestionBanks();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('删除失败: $e')),
          );
        }
      }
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
                      key: ValueKey(bank.id),
                      title: Text(bank.name),
                      subtitle: Text('${bank.questionCount} 道题目'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                QuestionDetailScreen(bank: bank),
                          ),
                        );
                      },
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
  const _NameDialog();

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
