import 'package:flutter/material.dart';
import '../services/platform_channel_service.dart';
import '../services/search_service.dart';

class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> with WidgetsBindingObserver {
  final PlatformChannelService _platformService = PlatformChannelService();
  final SearchService _searchService = SearchService();
  bool _isCapturing = false;
  bool _waitingForPermission = false;
  String _lastOcrText = '';
  String _lastAnswer = '';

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
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waitingForPermission) {
      _waitingForPermission = false;
      _checkPermissionAndStart();
    }
  }

  Future<void> _checkPermissionAndStart() async {
    final hasPermission = await _platformService.checkOverlayPermission();
    if (hasPermission) {
      await _platformService.showOverlay();
      await _platformService.startScreenCapture();
      if (mounted) {
        setState(() => _isCapturing = true);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('悬浮窗权限未授予，无法启动')),
        );
      }
    }
  }

  Future<void> _onOcrResult(String text) async {
    if (text == _lastOcrText) return;
    _lastOcrText = text;

    try {
      final result = await _searchService.search(text);
      if (result.isFound && mounted) {
        setState(() {
          _lastAnswer = result.answer ?? '';
        });

        await _platformService.updateOverlayContent(
          result.question,
          result.answer ?? '未找到答案',
          result.source ?? '',
        );
      }
    } catch (e) {
      // Ignore OCR processing errors
    }
  }

  Future<void> _toggleCapture() async {
    try {
      if (_isCapturing) {
        await _platformService.stopScreenCapture();
        await _platformService.hideOverlay();
        setState(() {
          _isCapturing = false;
          _lastOcrText = '';
          _lastAnswer = '';
        });
      } else {
        final hasPermission = await _platformService.checkOverlayPermission();
        if (!hasPermission) {
          _waitingForPermission = true;
          await _platformService.requestOverlayPermission();
          return;
        }

        await _platformService.showOverlay();
        await _platformService.startScreenCapture();
        setState(() => _isCapturing = true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCapturing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败: $e')),
        );
      }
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
