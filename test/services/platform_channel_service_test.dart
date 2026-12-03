import 'package:auto_souti/services/platform_channel_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:auto_souti/models/overlay_display_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.example.auto_souti/channel');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final service = PlatformChannelService();
  late List<MethodCall> calls;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('启动浮窗时将默认半透明背景传给 Android', () async {
    await service.showOverlay();
    expect(calls.single.method, 'showOverlay');
    expect(calls.single.arguments, {
      'opacity': 0.45,
      'size': '中等',
      'rememberPosition': true,
      ...(const OverlayDisplaySettings()).toPlatformMap()
    });
  });

  test('启动浮窗时读取用户保存的背景不透明度', () async {
    SharedPreferences.setMockInitialValues({'overlayOpacity': 0.25});
    await service.showOverlay();
    expect((calls.single.arguments as Map)['opacity'], 0.25);
  });

  test('旧设置为完全透明或不透明时限制到可调整的范围', () async {
    SharedPreferences.setMockInitialValues({'overlayOpacity': 0.0});
    await service.showOverlay();
    expect((calls.last.arguments as Map)['opacity'], 0.1);
    SharedPreferences.setMockInitialValues({'overlayOpacity': 1.0});
    await service.showOverlay();
    expect((calls.last.arguments as Map)['opacity'], 0.9);
  });

  test('启动时向原生浮窗传递默认尺寸和记住位置大小开关', () async {
    SharedPreferences.setMockInitialValues({
      'overlaySize': '大',
      'rememberPosition': false,
    });
    await service.showOverlay();
    expect(calls.single.arguments, {
      'opacity': 0.45,
      'size': '大',
      'rememberPosition': false,
      ...(const OverlayDisplaySettings()).toPlatformMap()
    });
  });

  test('显示设置在启动与实时更新时均传给原生浮窗', () async {
    SharedPreferences.setMockInitialValues({
      'overlayWidthDp': 320.0,
      'overlayBackgroundColor': 0xFF112233,
      'overlayFontColor': 0xFFFFFFFF,
      'overlayHighlightColor': 0xFFFFFF00,
      'hideOverlayMinimizeButton': true,
      'showSmartSearchDivider': false,
    });
    await service.showOverlay();
    final initial = calls.last.arguments as Map;
    expect(initial['widthDp'], 320.0);
    expect(initial['backgroundColor'], 0xFF112233);
    expect(initial['fontColor'], 0xFFFFFFFF);
    expect(initial['highlightColor'], 0xFFFFFF00);
    expect(initial['hideMinimizeButton'], true);
    expect(initial['showSmartSearchDivider'], false);
    await service.updateOverlayDisplaySettings(applyWidth: true);
    expect(calls.last.method, 'updateOverlayDisplaySettings');
    expect((calls.last.arguments as Map)['applyWidth'], true);
    expect((calls.last.arguments as Map)['widthDp'], 320.0);
  });

  test('实时更新背景不透明度通过平台通道传递', () async {
    await service.updateOverlayOpacity(0.3);
    expect(calls.single.method, 'updateOverlayOpacity');
    expect(calls.single.arguments, {'opacity': 0.3});
  });

  test('无效透明度恢复默认值，避免传递给原生视图', () async {
    for (final value in [
      double.nan,
      double.infinity,
      double.negativeInfinity
    ]) {
      expect(PlatformChannelService.normalizeOverlayOpacity(value), 0.45);
    }
  });
}
