import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';

class LocaleStore {
  LocaleStore._();

  static final LocaleStore instance = LocaleStore._();

  static const _key = 'preferred_locale';

  Locale? _cache;

  Future<Locale?> load() async {
    if (_cache != null) return _cache;
    final prefs = await SharedPreferences.getInstance();
    final languageCode = prefs.getString(_key);
    if (languageCode == null) return null;
    _cache = Locale(languageCode);
    return _cache;
  }

  Future<void> save(Locale locale) async {
    _cache = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, locale.languageCode);
  }
}
