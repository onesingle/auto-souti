import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/platform_channel_service.dart';
import '../models/overlay_display_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _captureFrequency = 1.0;
  String _captureRegion = '全屏';
  bool _autoStartCapture = false;

  String _overlaySize = '中等';
  double _overlayOpacity = PlatformChannelService.defaultOverlayOpacity;
  bool _rememberPosition = true;
  OverlayDisplaySettings _display = const OverlayDisplaySettings();

  String _matchMode = '智能匹配';
  bool _enableOnlineSearch = true;
  bool _showSimilarQuestions = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _captureFrequency = prefs.getDouble('captureFrequency') ?? 1.0;
      _captureRegion = prefs.getString('captureRegion') ?? '全屏';
      _autoStartCapture = prefs.getBool('autoStartCapture') ?? false;
      _overlaySize = prefs.getString('overlaySize') ?? '中等';
      _overlayOpacity = PlatformChannelService.normalizeOverlayOpacity(
          prefs.getDouble('overlayOpacity') ??
              PlatformChannelService.defaultOverlayOpacity);
      _rememberPosition = prefs.getBool('rememberPosition') ?? true;
      _display = OverlayDisplaySettings.fromPreferences(prefs);
      _matchMode = prefs.getString('matchMode') ?? '智能匹配';
      _enableOnlineSearch = prefs.getBool('enableOnlineSearch') ?? true;
      _showSimilarQuestions = prefs.getBool('showSimilarQuestions') ?? true;
    });
  }

  Future<void> _saveDisplaySetting(String key, Object value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is int) {
        await prefs.setInt(key, value);
      } else if (value is double) {
        await prefs.setDouble(key, value);
      } else if (value is String) {
        await prefs.setString(key, value);
      }
      if (key == 'overlaySize') await prefs.remove('overlayWidthDp');
      if (!mounted) return;
      setState(() {
        _overlaySize = prefs.getString('overlaySize') ?? '中等';
        _display = OverlayDisplaySettings.fromPreferences(prefs);
      });
      await PlatformChannelService().updateOverlayDisplaySettings(
        applyWidth: key == 'overlayWidthDp',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('保存显示设置失败: $error')),
      );
    }
  }

  Future<void> _pickColor(String title, String key, int current) async {
    final color = await showDialog<int>(
      context: context,
      builder: (_) => _ColorDialog(title: title, initialColor: current),
    );
    if (color != null && mounted) await _saveDisplaySetting(key, color);
  }

  Widget _colorTile(String title, String key, int value, {String? subtitle}) {
    final hex =
        '#${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    return ListTile(
      title: Text(title),
      subtitle: Text(subtitle == null ? hex : '$subtitle · $hex'),
      trailing: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Color(value),
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      onTap: () => _pickColor(title, key, value),
    );
  }

  Future<void> _updateOverlayOpacity(double opacity) async {
    setState(() => _overlayOpacity = opacity);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('overlayOpacity', opacity);
      await PlatformChannelService().updateOverlayOpacity(opacity);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('更新悬浮窗背景失败: $error')),
      );
    }
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('captureFrequency', _captureFrequency);
    await prefs.setString('captureRegion', _captureRegion);
    await prefs.setBool('autoStartCapture', _autoStartCapture);
    await prefs.setString('overlaySize', _overlaySize);
    await prefs.setDouble('overlayOpacity', _overlayOpacity);
    await prefs.setBool('rememberPosition', _rememberPosition);
    await prefs.setString('matchMode', _matchMode);
    await prefs.setBool('enableOnlineSearch', _enableOnlineSearch);
    await prefs.setBool('showSimilarQuestions', _showSimilarQuestions);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
      ),
      body: ListView(
        children: [
          _buildSectionHeader('录屏设置'),
          _buildSliderTile(
            '截图频率',
            '${_captureFrequency.toStringAsFixed(1)} 秒',
            _captureFrequency,
            0.5,
            2.0,
            (value) {
              setState(() => _captureFrequency = value);
              _saveSettings();
            },
          ),
          _buildDropdownTile(
            '识别区域',
            _captureRegion,
            ['全屏', '指定区域'],
            (value) {
              setState(() => _captureRegion = value!);
              _saveSettings();
            },
          ),
          _buildSwitchTile(
            '自动开始录屏',
            _autoStartCapture,
            (value) {
              setState(() => _autoStartCapture = value);
              _saveSettings();
            },
          ),
          _buildSectionHeader('显示设置'),
          _buildDropdownTile(
            '默认大小',
            _overlaySize,
            ['小', '中等', '大'],
            (value) {
              if (value != null) _saveDisplaySetting('overlaySize', value);
            },
          ),
          _buildSliderTile(
            '录屏搜题悬浮窗宽度',
            '${(_display.widthDp ?? _presetWidth).round()} dp',
            _display.widthDp ?? _presetWidth,
            180,
            600,
            (value) => _saveDisplaySetting('overlayWidthDp', value),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('宽度会自动限制在屏幕内；改变宽度后仍可拖动右下角自由缩放。'),
          ),
          _colorTile(
              '悬浮窗背景颜色', 'overlayBackgroundColor', _display.backgroundColor),
          _colorTile('悬浮窗字体颜色', 'overlayFontColor', _display.fontColor),
          _colorTile(
              '悬浮窗字体高亮颜色', 'overlayHighlightColor', _display.highlightColor,
              subtitle: '用于答案文字'),
          _buildSwitchTile(
            '不展示悬浮窗最小化按钮',
            _display.hideMinimizeButton,
            (value) => _saveDisplaySetting('hideOverlayMinimizeButton', value),
          ),
          _buildSliderTile(
            '背景不透明度（越低越透明）',
            '${(_overlayOpacity * 100).toInt()}%',
            _overlayOpacity,
            0.1,
            0.9,
            _updateOverlayOpacity,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text('展开悬浮窗后，拖动右下角 ↘ 可调整宽高；拖动顶部可移动位置。'),
          ),
          _buildSwitchTile(
            '记住位置和大小',
            _rememberPosition,
            (value) {
              setState(() => _rememberPosition = value);
              _saveSettings();
            },
          ),
          _buildSwitchTile(
            '关闭题库选择弹窗提示',
            _display.disableBankSelectionPrompt,
            (value) => _saveDisplaySetting('disableBankSelectionPrompt', value),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('关闭提示后，录屏搜题沿用上次选择的题库；未选择时搜索全部题库。'),
          ),
          _buildSwitchTile(
            '显示智能搜题分割线',
            _display.showSmartSearchDivider,
            (value) => _saveDisplaySetting('showSmartSearchDivider', value),
          ),
          _buildSectionHeader('搜索设置'),
          _buildDropdownTile(
            '匹配模式',
            _matchMode,
            ['精确匹配', '模糊匹配', '智能匹配'],
            (value) {
              setState(() => _matchMode = value!);
              _saveSettings();
            },
          ),
          _buildSwitchTile(
            '联网搜索',
            _enableOnlineSearch,
            (value) {
              setState(() => _enableOnlineSearch = value);
              _saveSettings();
            },
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('优先搜索本地题库；未命中时发送题目文字到必应搜索，返回网页参考摘要。'),
          ),
          _buildSwitchTile(
            '显示相似题目',
            _showSimilarQuestions,
            (value) {
              setState(() => _showSimilarQuestions = value);
              _saveSettings();
            },
          ),
        ],
      ),
    );
  }

  double get _presetWidth => switch (_overlaySize) {
        '小' => 220,
        '大' => 340,
        _ => 280,
      };

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.green,
        ),
      ),
    );
  }

  Widget _buildSwitchTile(
      String title, bool value, ValueChanged<bool> onChanged) {
    return ListTile(
      title: Text(title),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildDropdownTile(
    String title,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return ListTile(
      title: Text(title),
      trailing: DropdownButton<String>(
        value: value,
        items: items.map((item) {
          return DropdownMenuItem(
            value: item,
            child: Text(item),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildSliderTile(
    String title,
    String subtitle,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return ListTile(
      title: Text(title),
      subtitle: Slider(
        value: value,
        min: min,
        max: max,
        onChanged: onChanged,
      ),
      trailing: Text(subtitle),
    );
  }
}

class _ColorDialog extends StatefulWidget {
  final String title;
  final int initialColor;
  const _ColorDialog({required this.title, required this.initialColor});

  @override
  State<_ColorDialog> createState() => _ColorDialogState();
}

class _ColorDialogState extends State<_ColorDialog> {
  late final TextEditingController _controller;
  String? _error;
  static const _colors = [
    0xFFFFFFFF,
    0xFF000000,
    0xFF4CAF50,
    0xFFF44336,
    0xFF2196F3,
    0xFFFFEB3B,
    0xFFFF9800,
    0xFF9C27B0,
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: (widget.initialColor & 0xFFFFFF)
          .toRadixString(16)
          .padLeft(6, '0')
          .toUpperCase(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _controller.text.trim().replaceFirst(RegExp(r'^#'), '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(text)) {
      setState(() => _error = '请输入 6 位十六进制颜色，例如 FFFFFF');
      return;
    }
    Navigator.pop(context, 0xFF000000 | int.parse(text, radix: 16));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _colors
                    .map((value) => Semantics(
                          label:
                              '颜色 #${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
                          button: true,
                          child: InkWell(
                            onTap: () => setState(() {
                              _controller.text = (value & 0xFFFFFF)
                                  .toRadixString(16)
                                  .padLeft(6, '0')
                                  .toUpperCase();
                              _error = null;
                            }),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                  color: Color(value),
                                  border: Border.all(color: Colors.grey)),
                            ),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                decoration: InputDecoration(
                    labelText: '自定义颜色', prefixText: '#', errorText: _error),
                onSubmitted: (_) => _confirm(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('取消')),
          TextButton(onPressed: _confirm, child: const Text('确定')),
        ],
      );
}
