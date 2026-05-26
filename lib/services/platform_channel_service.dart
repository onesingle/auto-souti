import 'dart:async';
import 'package:flutter/services.dart';

class PlatformChannelService {
  static final PlatformChannelService _instance = PlatformChannelService._internal();
  factory PlatformChannelService() => _instance;
  PlatformChannelService._internal();

  static const MethodChannel _channel = MethodChannel('com.example.auto_souti/channel');
  static const EventChannel _eventChannel = EventChannel('com.example.auto_souti/ocr_events');

  Function(String)? onOcrResult;
  StreamSubscription? _subscription;

  void initialize() {
    if (_subscription != null) return;
    _subscription = _eventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is String) {
          onOcrResult?.call(event);
        }
      },
      onError: (e) {
        // EventChannel error, ignore
      },
    );
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }

  Future<bool> startScreenCapture() async {
    try {
      final result = await _channel.invokeMethod('startScreenCapture');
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
