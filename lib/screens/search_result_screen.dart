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

    if (_isSearching) return;
    setState(() => _isSearching = true);

    try {
      final result = await _searchService.search(query);
      if (mounted) {
        setState(() => _result = result);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('搜题失败，请稍后重试')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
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
      body: SingleChildScrollView(
        child: Padding(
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
                    onPressed: _isSearching ? null : _search,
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
              SelectableText(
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
              Text(
                '未找到答案${_result!.source == null ? '' : '：${_result!.source}'}',
                style: const TextStyle(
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
