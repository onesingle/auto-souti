import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/question_bank.dart';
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
      if (!mounted) return;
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
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final filePath = await _fileService.pickFile();
      if (!mounted || filePath == null) return;
      final name = await showDialog<String>(
        context: context,
        builder: (context) => const _NameDialog(),
      );
      if (!mounted || name == null || name.trim().isEmpty) return;

      final preview = await _fileService.previewFile(filePath, 0);
      if (!mounted) return;
      if (preview.warnings.isNotEmpty) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('导入检查'),
            content: SingleChildScrollView(
              child: Text(
                '发现 ${preview.questions.length} 道有效题目，'
                '${preview.warnings.length} 行缺少题目或答案。\n\n'
                '${preview.warnings.take(5).join('\n')}\n\n'
                '是否跳过这些行，仅导入有效题目？原文件不会修改。',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('导入有效题目'),
              ),
            ],
          ),
        );
        if (!mounted || confirmed != true) return;
      }
      final questions = preview.questions;
      final bank = QuestionBank(
        name: name.trim(),
        importTime: DateTime.now(),
      );
      await _dbService.importQuestionBank(bank, questions);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('成功导入 ${questions.length} 道题目')),
        );
      }

      if (mounted) await _loadQuestionBanks();
    } catch (e) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('题库导入失败'),
            content: SingleChildScrollView(
              child: SelectableText(
                '请确认文件为 CSV 或 XLSX，且包含题目和答案列。\n\n错误详情：\n$e',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: e.toString()));
                },
                child: const Text('复制错误'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('关闭'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
            onPressed: _isLoading ? null : _importQuestionBank,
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
