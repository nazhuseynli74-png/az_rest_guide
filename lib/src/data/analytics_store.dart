import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/analytics_event.dart';

class AnalyticsStore {
  AnalyticsStore._();

  static final AnalyticsStore instance = AnalyticsStore._();

  static const String _key = 'analytics_events';

  List<AnalyticsEvent>? _cache;

  Future<List<AnalyticsEvent>> load() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      _cache = [];
      return _cache!;
    }
    final List<dynamic> decoded = json.decode(raw) as List<dynamic>;
    _cache = decoded
        .map((entry) => AnalyticsEvent.fromJson(entry as Map<String, dynamic>))
        .toList();
    return _cache!;
  }

  Future<void> log(AnalyticsEvent event) async {
    final events = await load();
    events.insert(0, event);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      json.encode(events.map((entry) => entry.toJson()).toList()),
    );
  }

  Future<void> clear() async {
    _cache = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
