import 'dart:async';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/overlay_display_settings.dart';

class PlatformChannelService {
  static final PlatformChannelService _instance =
      PlatformChannelService._internal();
  factory PlatformChannelService() => _instance;
  PlatformChannelService._internal();

  static const defaultOverlayOpacity = 0.45;

  static double normalizeOverlayOpacity(double value) =>
      value.isFinite ? value.clamp(0.1, 0.9).toDouble() : defaultOverlayOpacity;

  static const MethodChannel _channel =
      MethodChannel('com.example.auto_souti/channel');
  static const EventChannel _eventChannel =
      EventChannel('com.example.auto_souti/ocr_events');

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
    final result = await _channel.invokeMethod<bool>('startScreenCapture');
    return result == true;
  }

  Future<void> stopScreenCapture() async {
    await _channel.invokeMethod('stopScreenCapture');
  }

  Future<void> showOverlay() async {
    final prefs = await SharedPreferences.getInstance();
    final opacity = normalizeOverlayOpacity(
        prefs.getDouble('overlayOpacity') ?? defaultOverlayOpacity);
    await _channel.invokeMethod('showOverlay', {
      'opacity': opacity,
      'size': prefs.getString('overlaySize') ?? '中等',
      'rememberPosition': prefs.getBool('rememberPosition') ?? true,
      ...OverlayDisplaySettings.fromPreferences(prefs).toPlatformMap(),
    });
  }

  Future<void> updateOverlayDisplaySettings({bool applyWidth = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await _channel.invokeMethod('updateOverlayDisplaySettings', {
      ...OverlayDisplaySettings.fromPreferences(prefs).toPlatformMap(),
      'applyWidth': applyWidth,
    });
  }

  Future<void> updateOverlayOpacity(double opacity) async {
    await _channel.invokeMethod('updateOverlayOpacity', {
      'opacity': normalizeOverlayOpacity(opacity),
    });
  }

  Future<void> hideOverlay() async {
    await _channel.invokeMethod('hideOverlay');
  }

  Future<void> updateOverlayContent(
      String question, String answer, String source) async {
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
