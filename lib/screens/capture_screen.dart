import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/question_bank.dart';
import '../models/overlay_display_settings.dart';
import '../services/database_service.dart';
import '../services/platform_channel_service.dart';
import '../services/search_service.dart';

class CaptureScreen extends StatefulWidget {
  final Future<List<QuestionBank>> Function()? loadQuestionBanks;
  const CaptureScreen({super.key, this.loadQuestionBanks});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen>
    with WidgetsBindingObserver {
  final PlatformChannelService _platformService = PlatformChannelService();
  final SearchService _searchService = SearchService();
  bool _isCapturing = false;
  bool _waitingForPermission = false;
  bool _isBusy = false;
  int _ocrRequestId = 0;
  String _lastOcrText = '';
  String _lastAnswer = '';
  int? _selectedBankId;
  bool _showSmartSearchDivider = true;

  Future<bool> _chooseQuestionBank() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return false;
    final display = OverlayDisplaySettings.fromPreferences(prefs);
    _showSmartSearchDivider = display.showSmartSearchDivider;
    final saved = prefs.getInt('captureBankId') ?? -1;
    if (display.disableBankSelectionPrompt && saved < 0) {
      _selectedBankId = null;
      return true;
    }
    final banks = await (widget.loadQuestionBanks?.call() ??
        DatabaseService().getAllQuestionBanks());
    if (!mounted) return false;
    var selected = banks.any((bank) => bank.id == saved) ? saved : -1;
    if (!display.disableBankSelectionPrompt) {
      final choice = await showDialog<int>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('选择搜题题库'),
            content: SizedBox(
              width: 320,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButton<int>(
                    value: selected,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(value: -1, child: Text('全部题库')),
                      ...banks.where((bank) => bank.id != null).map((bank) =>
                          DropdownMenuItem(
                              value: bank.id!, child: Text(bank.name))),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => selected = value ?? -1),
                  ),
                  const Text('可在显示设置中关闭此提示，之后沿用上次选择。'),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('取消')),
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, selected),
                  child: const Text('开始搜题')),
            ],
          ),
        ),
      );
      if (!mounted || choice == null) return false;
      selected = choice;
    }
    await prefs.setInt('captureBankId', selected);
    _selectedBankId = selected < 0 ? null : selected;
    return mounted;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _platformService.initialize();
    _platformService.onOcrResult = _onOcrResult;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _platformService.onOcrResult = null;
    _platformService.dispose();
    _ocrRequestId++;
    if (_isCapturing) {
      _isCapturing = false;
      unawaited(_stopAfterDispose());
    }
    super.dispose();
  }

  Future<void> _stopCaptureServices() async {
    try {
      await _platformService.stopScreenCapture();
    } finally {
      await _platformService.hideOverlay();
    }
  }

  Future<void> _stopAfterDispose() async {
    try {
      await _stopCaptureServices();
    } catch (error) {
      // There is no page left to display an error, but both cleanup calls
      // have been attempted and the asynchronous error must be handled.
      debugPrint('录屏页面退出清理失败: $error');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waitingForPermission) {
      _waitingForPermission = false;
      _toggleCapture(requestPermission: false);
    }
  }

  Future<void> _onOcrResult(String text) async {
    final query = text.trim();
    if (!mounted || !_isCapturing || query.isEmpty || query == _lastOcrText) {
      return;
    }
    final requestId = ++_ocrRequestId;
    setState(() {
      _lastOcrText = query;
      _lastAnswer = '正在搜题（优先本地，未命中再联网）...';
    });

    try {
      final result =
          await _searchService.search(query, bankId: _selectedBankId);
      if (mounted && _isCapturing && requestId == _ocrRequestId) {
        setState(() {
          _lastAnswer = result.isFound
              ? result.answer ?? '未找到答案'
              : '未找到答案${result.source == null ? '' : '：${result.source}'}';
        });

        await _platformService.updateOverlayContent(
          result.question,
          _lastAnswer,
          result.source ?? '',
        );
      }
    } catch (e) {
      if (mounted && requestId == _ocrRequestId) {
        _lastOcrText = '';
      }
    }
  }

  Future<void> _toggleCapture({bool requestPermission = true}) async {
    if (_isBusy || _waitingForPermission) return;
    setState(() => _isBusy = true);
    try {
      if (_isCapturing) {
        setState(() {
          _isCapturing = false;
          _lastOcrText = '';
          _lastAnswer = '';
        });
        _ocrRequestId++;
        await _stopCaptureServices();
      } else {
        if (requestPermission && !await _chooseQuestionBank()) return;
        if (!mounted) return;
        final hasPermission = await _platformService.checkOverlayPermission();
        if (!mounted) return;
        if (!hasPermission) {
          if (!requestPermission) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('悬浮窗权限未授予，无法启动')),
            );
            return;
          }
          _waitingForPermission = true;
          await _platformService.requestOverlayPermission();
          return;
        }

        final started = await _platformService.startScreenCapture();
        if (!started) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('未获得录屏授权，录屏未启动')),
            );
          }
          return;
        }
        if (!mounted) {
          await _platformService.stopScreenCapture();
          return;
        }
        try {
          await _platformService.showOverlay();
        } catch (_) {
          await _platformService.stopScreenCapture();
          rethrow;
        }
        if (!mounted) {
          await _stopCaptureServices();
          return;
        }
        setState(() => _isCapturing = true);
      }
    } catch (e) {
      _waitingForPermission = false;
      if (mounted) {
        setState(() => _isCapturing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('录屏搜题'),
      ),
      body: SingleChildScrollView(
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
              onPressed:
                  _isBusy || _waitingForPermission ? null : _toggleCapture,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isCapturing ? Colors.red : Colors.green,
                padding:
                    const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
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
                      if (_showSmartSearchDivider) const Divider(),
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
