import 'dart:async';

import 'package:auto_souti/screens/capture_screen.dart';
import 'package:auto_souti/services/platform_channel_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:auto_souti/models/question_bank.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.example.auto_souti/channel');
  const events = MethodChannel('com.example.auto_souti/ocr_events');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<String> calls;
  late bool overlayPermission;
  late Future<bool> Function() startCapture;
  late bool failOverlay;
  late bool failStop;
  late Future<void> Function() showOverlay;

  setUp(() {
    SharedPreferences.setMockInitialValues(
        {'disableBankSelectionPrompt': true});
    calls = [];
    overlayPermission = true;
    startCapture = () async => true;
    failOverlay = false;
    failStop = false;
    showOverlay = () async {};
    messenger.setMockMethodCallHandler(events, (_) async => null);
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'checkOverlayPermission':
          return overlayPermission;
        case 'startScreenCapture':
          return startCapture();
        case 'showOverlay':
          if (failOverlay) throw PlatformException(code: 'OVERLAY_FAILED');
          await showOverlay();
          return null;
        case 'stopScreenCapture':
          if (failStop) throw PlatformException(code: 'STOP_FAILED');
          return null;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    PlatformChannelService().onOcrResult = null;
    PlatformChannelService().dispose();
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(events, null);
  });

  Future<void> openScreen(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: CaptureScreen()));
    await tester.pumpAndSettle();
  }

  testWidgets('取消授权后不显示录屏中，也不启动浮窗', (tester) async {
    startCapture = () async => false;
    await openScreen(tester);
    await tester.tap(find.text('开始录屏'));
    await tester.pumpAndSettle();

    expect(find.text('正在录屏搜题...'), findsNothing);
    expect(find.text('开始录屏'), findsOneWidget);
    expect(find.text('未获得录屏授权，录屏未启动'), findsOneWidget);
    expect(calls, isNot(contains('showOverlay')));
  });

  testWidgets('授权后启动浮窗，停止时关闭两个服务', (tester) async {
    await openScreen(tester);
    await tester.tap(find.text('开始录屏'));
    await tester.pumpAndSettle();

    expect(find.text('正在录屏搜题...'), findsOneWidget);
    expect(calls.indexOf('startScreenCapture'),
        lessThan(calls.indexOf('showOverlay')));
    await tester.tap(find.text('停止录屏'));
    await tester.pumpAndSettle();

    expect(find.text('开始录屏'), findsOneWidget);
    expect(calls, containsAllInOrder(['stopScreenCapture', 'hideOverlay']));
  });

  testWidgets('授权等待期间禁止重复启动', (tester) async {
    final permission = Completer<bool>();
    startCapture = () => permission.future;
    await openScreen(tester);
    await tester.tap(find.text('开始录屏'));
    await tester.pump();
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull);
    await tester.tap(find.text('开始录屏'));
    await tester.pump();
    expect(
        calls.where((method) => method == 'startScreenCapture'), hasLength(1));
    permission.complete(false);
    await tester.pumpAndSettle();
  });

  testWidgets('平台错误显示操作失败而不是伪装为授权取消', (tester) async {
    startCapture = () async => throw PlatformException(code: 'CAPTURE_FAILED');
    await openScreen(tester);
    await tester.tap(find.text('开始录屏'));
    await tester.pumpAndSettle();

    expect(find.textContaining('操作失败:'), findsOneWidget);
    expect(find.text('开始录屏'), findsOneWidget);
    expect(calls, isNot(contains('showOverlay')));
  });

  testWidgets('浮窗启动失败时停止录屏', (tester) async {
    failOverlay = true;
    await openScreen(tester);
    await tester.tap(find.text('开始录屏'));
    await tester.pumpAndSettle();

    expect(
        calls,
        containsAllInOrder(
            ['startScreenCapture', 'showOverlay', 'stopScreenCapture']));
    expect(find.text('开始录屏'), findsOneWidget);
    expect(find.textContaining('操作失败:'), findsOneWidget);
  });

  testWidgets('等待授权时退出页面不会调用已销毁的状态', (tester) async {
    final permission = Completer<bool>();
    startCapture = () => permission.future;
    await openScreen(tester);
    await tester.tap(find.text('开始录屏'));
    await tester.pump();
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    permission.complete(true);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(calls, contains('stopScreenCapture'));
    expect(calls, isNot(contains('showOverlay')));
  });

  testWidgets('拒绝悬浮窗权限后返回页面不会启动录屏', (tester) async {
    overlayPermission = false;
    await openScreen(tester);
    await tester.tap(find.text('开始录屏'));
    await tester.pumpAndSettle();
    expect(calls, contains('requestOverlayPermission'));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(calls, isNot(contains('startScreenCapture')));
    expect(find.text('悬浮窗权限未授予，无法启动'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNotNull);
  });

  testWidgets('录屏中退出页面会停止录屏并关闭浮窗', (tester) async {
    await openScreen(tester);
    await tester.tap(find.text('开始录屏'));
    await tester.pumpAndSettle();
    calls.clear();

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpAndSettle();

    expect(calls, ['stopScreenCapture', 'hideOverlay']);
    expect(PlatformChannelService().onOcrResult, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('退出清理时录屏停止失败仍关闭浮窗且不抛未处理异常', (tester) async {
    await openScreen(tester);
    await tester.tap(find.text('开始录屏'));
    await tester.pumpAndSettle();
    failStop = true;
    calls.clear();

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpAndSettle();

    expect(calls, ['stopScreenCapture', 'hideOverlay']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('浮窗启动期间退出页面会清理已启动的服务', (tester) async {
    final overlay = Completer<void>();
    showOverlay = () => overlay.future;
    await openScreen(tester);
    await tester.tap(find.text('开始录屏'));
    await tester.pump();
    expect(calls, contains('showOverlay'));

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    overlay.complete();
    await tester.pumpAndSettle();

    expect(calls, containsAllInOrder(['stopScreenCapture', 'hideOverlay']));
    expect(tester.takeException(), isNull);
  });

  testWidgets('未开始录屏时退出页面不调用停止服务', (tester) async {
    await openScreen(tester);
    calls.clear();
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpAndSettle();

    expect(calls, isEmpty);
  });

  testWidgets('启动前可选择题库并保存选择', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
        home: CaptureScreen(
      loadQuestionBanks: () async => [
        QuestionBank(id: 7, name: '专业知识', importTime: DateTime(2026)),
      ],
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('开始录屏'));
    await tester.pumpAndSettle();
    expect(find.text('选择搜题题库'), findsOneWidget);
    expect(calls, isNot(contains('startScreenCapture')));
    tester
        .widget<DropdownButton<int>>(find.byType(DropdownButton<int>))
        .onChanged!(7);
    await tester.pumpAndSettle();
    await tester.tap(find.text('开始搜题'));
    await tester.pumpAndSettle();
    expect((await SharedPreferences.getInstance()).getInt('captureBankId'), 7);
    expect(calls, contains('startScreenCapture'));
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpAndSettle();
  });

  testWidgets('取消题库选择不会申请录屏授权', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
        MaterialApp(home: CaptureScreen(loadQuestionBanks: () async => [])));
    await tester.pumpAndSettle();
    await tester.tap(find.text('开始录屏'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(calls, isNot(contains('startScreenCapture')));
    expect(find.text('开始录屏'), findsOneWidget);
  });

  testWidgets('关闭提示后沿用已选题库，已删除的题库回退到全部', (tester) async {
    SharedPreferences.setMockInitialValues(
        {'disableBankSelectionPrompt': true, 'captureBankId': 99});
    await tester.pumpWidget(
        MaterialApp(home: CaptureScreen(loadQuestionBanks: () async => [])));
    await tester.pumpAndSettle();
    await tester.tap(find.text('开始录屏'));
    await tester.pumpAndSettle();
    expect(find.text('选择搜题题库'), findsNothing);
    expect((await SharedPreferences.getInstance()).getInt('captureBankId'), -1);
    expect(calls, contains('startScreenCapture'));
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpAndSettle();
  });
}
