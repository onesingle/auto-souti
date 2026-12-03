import 'package:auto_souti/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.example.auto_souti/channel');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    SharedPreferences.setMockInitialValues({});
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Finder opacitySlider() => find.descendant(
        of: find.widgetWithText(ListTile, '背景不透明度（越低越透明）'),
        matching: find.byType(Slider),
      );

  testWidgets('联网搜索默认开启，可关闭并在重新打开设置后保留', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('联网搜索'), 400);
    final toggle = find.descendant(
      of: find.widgetWithText(ListTile, '联网搜索'),
      matching: find.byType(Switch),
    );
    expect(tester.widget<Switch>(toggle).value, true);
    tester.widget<Switch>(toggle).onChanged!(false);
    await tester.pumpAndSettle();
    expect((await SharedPreferences.getInstance()).getBool('enableOnlineSearch'), false);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('联网搜索'), 400);
    expect(tester.widget<Switch>(toggle).value, false);
  });

  testWidgets('透明度默认值能透出底层内容，调整后保存并通知原生浮窗', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('背景不透明度（越低越透明）'), 400);
    await tester.ensureVisible(opacitySlider());
    expect(tester.widget<Slider>(opacitySlider()).value, 0.45);

    tester.widget<Slider>(opacitySlider()).onChanged!(0.25);
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('overlayOpacity'), 0.25);
    expect(calls.single.method, 'updateOverlayOpacity');
    expect(calls.single.arguments, {'opacity': 0.25});
    expect(find.text('25%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('旧版完全透明设置不会令设置滑块越界', (tester) async {
    SharedPreferences.setMockInitialValues({'overlayOpacity': 0.0});
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('背景不透明度（越低越透明）'), 400);
    await tester.ensureVisible(opacitySlider());
    expect(tester.widget<Slider>(opacitySlider()).value, 0.1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('显示设置宽度和三个开关均可保存', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('录屏搜题悬浮窗宽度'), 300);
    final slider = find.descendant(
        of: find.widgetWithText(ListTile, '录屏搜题悬浮窗宽度'),
        matching: find.byType(Slider));
    tester.widget<Slider>(slider).onChanged!(360.0);
    await tester.pumpAndSettle();
    expect((await SharedPreferences.getInstance()).getDouble('overlayWidthDp'),
        360.0);
    for (final entry in {
      '不展示悬浮窗最小化按钮': 'hideOverlayMinimizeButton',
      '关闭题库选择弹窗提示': 'disableBankSelectionPrompt',
      '显示智能搜题分割线': 'showSmartSearchDivider',
    }.entries) {
      await tester.scrollUntilVisible(find.text(entry.key), 300);
      final switchFinder = find.descendant(
          of: find.widgetWithText(ListTile, entry.key),
          matching: find.byType(Switch));
      final value = tester.widget<Switch>(switchFinder).value;
      tester.widget<Switch>(switchFinder).onChanged!(!value);
      await tester.pumpAndSettle();
      expect(
          (await SharedPreferences.getInstance()).getBool(entry.value), !value);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('颜色支持自定义输入，拒绝错误格式并保存有效颜色', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('悬浮窗背景颜色'), 300);
    await tester.tap(find.text('悬浮窗背景颜色'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.textContaining('请输入 6 位'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '#123456');
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(
        (await SharedPreferences.getInstance())
            .getInt('overlayBackgroundColor'),
        0xFF123456);
    expect(calls.last.method, 'updateOverlayDisplaySettings');
    expect((calls.last.arguments as Map)['backgroundColor'], 0xFF123456);
    expect(tester.takeException(), isNull);
  });

  testWidgets('选择默认大小会重置自定义宽度', (tester) async {
    SharedPreferences.setMockInitialValues({'overlayWidthDp': 500.0});
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('默认大小'), 300);
    final dropdown = find.descendant(
        of: find.widgetWithText(ListTile, '默认大小'),
        matching: find.byType(DropdownButton<String>));
    tester.widget<DropdownButton<String>>(dropdown).onChanged!('小');
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('overlaySize'), '小');
    expect(prefs.containsKey('overlayWidthDp'), false);
    expect(tester.takeException(), isNull);
  });
}
