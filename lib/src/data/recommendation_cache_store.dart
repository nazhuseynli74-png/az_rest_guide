import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class RecommendationCacheStore {
  RecommendationCacheStore._();

  static final RecommendationCacheStore instance = RecommendationCacheStore._();

  static const String _prefix = 'recommendation_cache_';

  Future<void> saveIds(String key, List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix$key', json.encode(ids));
  }

  Future<List<String>?> loadIds(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      final decoded = json.decode(raw) as List<dynamic>;
      return decoded.map((entry) => entry as String).toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((it) => it.startsWith(_prefix));
    for (final key in keys) {
      await prefs.remove(key);
    }
  }
}
