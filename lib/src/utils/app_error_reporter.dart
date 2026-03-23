import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppErrorReporter {
  AppErrorReporter._();

  static final AppErrorReporter instance = AppErrorReporter._();

  static const String _storageKey = 'recent_app_errors';
  static const int _maxEntries = 30;

  Future<void> record(
    Object error,
    StackTrace stackTrace, {
    String source = 'app',
  }) async {
    final entry = <String, String>{
      'source': source,
      'error': error.toString(),
      'stack': stackTrace.toString(),
      'timestamp': DateTime.now().toIso8601String(),
    };

    debugPrint('[$source] $error');
    debugPrintStack(stackTrace: stackTrace);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    final list = raw == null || raw.isEmpty
        ? <Map<String, dynamic>>[]
        : (json.decode(raw) as List<dynamic>)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
    list.insert(0, entry);
    if (list.length > _maxEntries) {
      list.removeRange(_maxEntries, list.length);
    }
    await prefs.setString(_storageKey, json.encode(list));
  }
}
