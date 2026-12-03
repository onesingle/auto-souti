import 'package:shared_preferences/shared_preferences.dart';

class OverlayDisplaySettings {
  final double? widthDp;
  final int backgroundColor;
  final int fontColor;
  final int highlightColor;
  final bool hideMinimizeButton;
  final bool disableBankSelectionPrompt;
  final bool showSmartSearchDivider;

  const OverlayDisplaySettings({
    this.widthDp,
    this.backgroundColor = 0xFFFFFFFF,
    this.fontColor = 0xFF000000,
    this.highlightColor = 0xFF4CAF50,
    this.hideMinimizeButton = false,
    this.disableBankSelectionPrompt = false,
    this.showSmartSearchDivider = true,
  });

  factory OverlayDisplaySettings.fromPreferences(SharedPreferences prefs) {
    final width = prefs.getDouble('overlayWidthDp');
    int color(String key, int fallback) =>
        0xFF000000 | ((prefs.getInt(key) ?? fallback) & 0xFFFFFF);
    return OverlayDisplaySettings(
      widthDp: width != null && width.isFinite
          ? width.clamp(180.0, 600.0).toDouble()
          : null,
      backgroundColor: color('overlayBackgroundColor', 0xFFFFFFFF),
      fontColor: color('overlayFontColor', 0xFF000000),
      highlightColor: color('overlayHighlightColor', 0xFF4CAF50),
      hideMinimizeButton: prefs.getBool('hideOverlayMinimizeButton') ?? false,
      disableBankSelectionPrompt:
          prefs.getBool('disableBankSelectionPrompt') ?? false,
      showSmartSearchDivider: prefs.getBool('showSmartSearchDivider') ?? true,
    );
  }

  Map<String, Object?> toPlatformMap() => {
        'widthDp': widthDp,
        'backgroundColor': backgroundColor,
        'fontColor': fontColor,
        'highlightColor': highlightColor,
        'hideMinimizeButton': hideMinimizeButton,
        'showSmartSearchDivider': showSmartSearchDivider,
      };
}
