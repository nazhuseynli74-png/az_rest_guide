import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeStore {
  ThemeStore._();

  static final ThemeStore instance = ThemeStore._();

  static const _key = 'preferred_theme_mode';

  ThemeMode? _cache;

  Future<ThemeMode?> load() async {
    if (_cache != null) return _cache;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    switch (raw) {
      case 'light':
        return _cache = ThemeMode.light;
      case 'dark':
        return _cache = ThemeMode.dark;
      case 'system':
        return _cache = ThemeMode.system;
      default:
        return null;
    }
  }

  Future<void> save(ThemeMode mode) async {
    _cache = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }
}
