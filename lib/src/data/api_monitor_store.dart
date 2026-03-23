import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ApiMonitorEntry {
  final String endpoint;
  final bool success;
  final String message;
  final DateTime updatedAt;

  const ApiMonitorEntry({
    required this.endpoint,
    required this.success,
    required this.message,
    required this.updatedAt,
  });

  factory ApiMonitorEntry.fromJson(Map<String, dynamic> json) => ApiMonitorEntry(
        endpoint: json['endpoint'] as String,
        success: json['success'] as bool,
        message: json['message'] as String,
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'endpoint': endpoint,
        'success': success,
        'message': message,
        'updatedAt': updatedAt.toIso8601String(),
      };
}

class ApiMonitorStore {
  ApiMonitorStore._();

  static final ApiMonitorStore instance = ApiMonitorStore._();

  static const String _key = 'api_monitor_entries';
  Map<String, ApiMonitorEntry>? _cache;

  Future<Map<String, ApiMonitorEntry>> load() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      _cache = const {};
      return _cache!;
    }
    final decoded = json.decode(raw) as Map<String, dynamic>;
    _cache = decoded.map((key, value) => MapEntry(
          key,
          ApiMonitorEntry.fromJson(value as Map<String, dynamic>),
        ));
    return _cache!;
  }

  Future<void> logSuccess(String endpoint, String message) async {
    await _save(endpoint, true, message);
  }

  Future<void> logFailure(String endpoint, String message) async {
    await _save(endpoint, false, message);
  }

  Future<void> _save(String endpoint, bool success, String message) async {
    final entry = ApiMonitorEntry(
      endpoint: endpoint,
      success: success,
      message: message,
      updatedAt: DateTime.now(),
    );
    final entries = await load();
    final updated = {...entries, endpoint: entry};
    _cache = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, json.encode(updated.map((key, value) => MapEntry(key, value.toJson()))));
  }
}
