import 'package:shared_preferences/shared_preferences.dart';

class AccessibilitySettings {
  const AccessibilitySettings({
    this.textScale = 1.0,
    this.highContrast = false,
  });

  final double textScale;
  final bool highContrast;

  AccessibilitySettings copyWith({
    double? textScale,
    bool? highContrast,
  }) {
    return AccessibilitySettings(
      textScale: textScale ?? this.textScale,
      highContrast: highContrast ?? this.highContrast,
    );
  }
}

class AccessibilityStore {
  AccessibilityStore._();

  static final AccessibilityStore instance = AccessibilityStore._();

  static const _textScaleKey = 'accessibility_text_scale';
  static const _highContrastKey = 'accessibility_high_contrast';

  AccessibilitySettings? _cache;

  Future<AccessibilitySettings> load() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    _cache = AccessibilitySettings(
      textScale: prefs.getDouble(_textScaleKey) ?? 1.0,
      highContrast: prefs.getBool(_highContrastKey) ?? false,
    );
    return _cache!;
  }

  Future<void> save(AccessibilitySettings settings) async {
    _cache = settings;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_textScaleKey, settings.textScale);
    await prefs.setBool(_highContrastKey, settings.highContrast);
  }
}
