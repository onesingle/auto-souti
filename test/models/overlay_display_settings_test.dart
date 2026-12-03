import 'package:auto_souti/models/overlay_display_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('旧安装使用默认显示设置，保留已有拖动尺寸', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = OverlayDisplaySettings.fromPreferences(
        await SharedPreferences.getInstance());
    expect(settings.widthDp, isNull);
    expect(settings.backgroundColor, 0xFFFFFFFF);
    expect(settings.fontColor, 0xFF000000);
    expect(settings.highlightColor, 0xFF4CAF50);
    expect(settings.hideMinimizeButton, false);
    expect(settings.disableBankSelectionPrompt, false);
    expect(settings.showSmartSearchDivider, true);
  });

  test('宽度限制范围，颜色忽略透明通道并保持不透明度设置独立', () async {
    SharedPreferences.setMockInitialValues(
        {'overlayWidthDp': 900.0, 'overlayBackgroundColor': 0x00112233});
    final settings = OverlayDisplaySettings.fromPreferences(
        await SharedPreferences.getInstance());
    expect(settings.widthDp, 600.0);
    expect(settings.backgroundColor, 0xFF112233);
    SharedPreferences.setMockInitialValues({'overlayWidthDp': double.nan});
    expect(
        OverlayDisplaySettings.fromPreferences(
                await SharedPreferences.getInstance())
            .widthDp,
        isNull);
  });
}
