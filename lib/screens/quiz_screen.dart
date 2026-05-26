import 'package:flutter/material.dart';
import '../models/question.dart';

class QuizScreen extends StatefulWidget {
  final List<Question> questions;
  const QuizScreen({super.key, required this.questions});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _currentIndex = 0;
  String? _selectedAnswer;
  bool _answered = false;
  int _correctCount = 0;
  bool _quizFinished = false;
  final Map<int, String?> _answers = {};

  void _selectAnswer(String option) {
    if (_answered) return;
    setState(() {
      _selectedAnswer = option;
      _answered = true;
      _answers[_currentIndex] = option;
      if (option == widget.questions[_currentIndex].answer) {
        _correctCount++;
      }
    });
  }

  void _nextQuestion() {
    if (_currentIndex < widget.questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedAnswer = _answers[_currentIndex];
        _answered = _answers.containsKey(_currentIndex);
      });
    } else {
      setState(() => _quizFinished = true);
    }
  }

  void _previousQuestion() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
        _selectedAnswer = _answers[_currentIndex];
        _answered = _answers.containsKey(_currentIndex);
      });
    }
  }

  void _restartQuiz() {
    setState(() {
      _currentIndex = 0;
      _selectedAnswer = null;
      _answered = false;
      _correctCount = 0;
      _quizFinished = false;
      _answers.clear();
    });
  }

  Color _getOptionColor(String option) {
    if (!_answered) return Theme.of(context).cardColor;
    final question = widget.questions[_currentIndex];
    if (option == question.answer) {
      return Colors.green.shade50;
    }
    if (option == _selectedAnswer && option != question.answer) {
      return Colors.red.shade50;
    }
    return Theme.of(context).cardColor;
  }

  IconData? _getOptionIcon(String option) {
    if (!_answered) return null;
    final question = widget.questions[_currentIndex];
    if (option == question.answer) return Icons.check_circle;
    if (option == _selectedAnswer) return Icons.cancel;
    return null;
  }

  Widget _buildOptionCard(String option, String optionText) {
    final question = widget.questions[_currentIndex];
    return Card(
      color: _getOptionColor(option),
      child: InkWell(
        onTap: _answered ? null : () => _selectAnswer(option),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Text('$option. ',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              Expanded(child: Text(optionText)),
              if (_getOptionIcon(option) != null)
                Icon(
                  _getOptionIcon(option),
                  color: option == question.answer
                      ? Colors.green
                      : Colors.red,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuizContent() {
    final question = widget.questions[_currentIndex];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Text('第 ${_currentIndex + 1} / ${widget.questions.length} 题'),
              const SizedBox(width: 16),
              Expanded(
                child: LinearProgressIndicator(
                  value: (_currentIndex + 1) / widget.questions.length,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            question.question,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            children: [
              if (question.optionA != null)
                _buildOptionCard('A', question.optionA!),
              if (question.optionB != null)
                _buildOptionCard('B', question.optionB!),
              if (question.optionC != null)
                _buildOptionCard('C', question.optionC!),
              if (question.optionD != null)
                _buildOptionCard('D', question.optionD!),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              if (_currentIndex > 0)
                OutlinedButton.icon(
                  onPressed: _previousQuestion,
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('上一题'),
                ),
              const Spacer(),
              if (_answered)
                ElevatedButton.icon(
                  onPressed: _nextQuestion,
                  icon: Icon(_currentIndex == widget.questions.length - 1
                      ? Icons.flag
                      : Icons.arrow_forward),
                  label: Text(
                      _currentIndex == widget.questions.length - 1
                          ? '完成'
                          : '下一题'),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultContent() {
    final score = widget.questions.isEmpty
        ? 0
        : (_correctCount / widget.questions.length * 100).round();
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.emoji_events, size: 80, color: Colors.amber),
          const SizedBox(height: 20),
          const Text('答题完成！',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Text(
            '得分: $score',
            style: const TextStyle(
                fontSize: 48, fontWeight: FontWeight.bold, color: Colors.green),
          ),
          const SizedBox(height: 8),
          Text(
            '答对 $_correctCount / ${widget.questions.length} 题',
            style: const TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: _restartQuiz,
            icon: const Icon(Icons.replay),
            label: const Text('重新做题'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('返回题库'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('做题'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Center(
              child: Text('$_correctCount / ${widget.questions.length}',
                  style: const TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
      body: _quizFinished ? _buildResultContent() : _buildQuizContent(),
    );
  }
}
