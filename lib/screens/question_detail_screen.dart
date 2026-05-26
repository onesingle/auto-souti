import 'package:flutter/material.dart';
import '../models/question_bank.dart';
import '../models/question.dart';
import '../services/database_service.dart';
import 'quiz_screen.dart';

class QuestionDetailScreen extends StatefulWidget {
  final QuestionBank bank;
  const QuestionDetailScreen({super.key, required this.bank});

  @override
  State<QuestionDetailScreen> createState() => _QuestionDetailScreenState();
}

class _QuestionDetailScreenState extends State<QuestionDetailScreen> {
  final DatabaseService _dbService = DatabaseService();
  List<Question> _questions = [];
  bool _isLoading = true;
  final Set<int> _expandedQuestions = {};

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() => _isLoading = true);
    try {
      final questions = await _dbService.getQuestionsByBankId(widget.bank.id!);
      setState(() {
        _questions = questions;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载题目失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _toggleAnswer(int index) {
    setState(() {
      if (_expandedQuestions.contains(index)) {
        _expandedQuestions.remove(index);
      } else {
        _expandedQuestions.add(index);
      }
    });
  }

  Widget? _buildAnswerSection(Question question, int index) {
    if (!_expandedQuestions.contains(index)) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (question.optionA != null) Text('A. ${question.optionA}'),
        if (question.optionB != null) Text('B. ${question.optionB}'),
        if (question.optionC != null) Text('C. ${question.optionC}'),
        if (question.optionD != null) Text('D. ${question.optionD}'),
        const SizedBox(height: 4),
        Text(
          '正确答案: ${question.answer}',
          style: const TextStyle(
            color: Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  void _startQuiz() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QuizScreen(questions: _questions),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.bank.name),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    '共 ${_questions.length} 道题目',
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ),
                Expanded(
                  child: _questions.isEmpty
                      ? const Center(child: Text('暂无题目'))
                      : ListView.builder(
                          itemCount: _questions.length,
                          itemBuilder: (context, index) {
                            final question = _questions[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 4),
                              child: ListTile(
                                title: Text(
                                  '${index + 1}. ${question.question}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: _buildAnswerSection(question, index),
                                onTap: () => _toggleAnswer(index),
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _questions.isEmpty ? null : _startQuiz,
                      icon: const Icon(Icons.quiz),
                      label: const Text('开始做题'),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
