import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  double _overlayOpacity = 0.8;
  bool _rememberPosition = true;

  String _matchMode = '智能匹配';
  bool _enableOnlineSearch = false;
  bool _showSimilarQuestions = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _captureFrequency = prefs.getDouble('captureFrequency') ?? 1.0;
      _captureRegion = prefs.getString('captureRegion') ?? '全屏';
      _autoStartCapture = prefs.getBool('autoStartCapture') ?? false;
      _overlaySize = prefs.getString('overlaySize') ?? '中等';
      _overlayOpacity = prefs.getDouble('overlayOpacity') ?? 0.8;
      _rememberPosition = prefs.getBool('rememberPosition') ?? true;
      _matchMode = prefs.getString('matchMode') ?? '智能匹配';
      _enableOnlineSearch = prefs.getBool('enableOnlineSearch') ?? false;
      _showSimilarQuestions = prefs.getBool('showSimilarQuestions') ?? true;
    });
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

          _buildSectionHeader('浮窗设置'),
          _buildDropdownTile(
            '默认大小',
            _overlaySize,
            ['小', '中等', '大'],
            (value) {
              setState(() => _overlaySize = value!);
              _saveSettings();
            },
          ),
          _buildSliderTile(
            '透明度',
            '${(_overlayOpacity * 100).toInt()}%',
            _overlayOpacity,
            0.0,
            1.0,
            (value) {
              setState(() => _overlayOpacity = value);
              _saveSettings();
            },
          ),
          _buildSwitchTile(
            '记住位置和大小',
            _rememberPosition,
            (value) {
              setState(() => _rememberPosition = value);
              _saveSettings();
            },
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

  Widget _buildSwitchTile(String title, bool value, ValueChanged<bool> onChanged) {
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
