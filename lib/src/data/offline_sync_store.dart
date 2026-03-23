import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class OfflineSyncAction {
  const OfflineSyncAction({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
  });

  final String id;
  final String type;
  final Map<String, dynamic> payload;
  final DateTime createdAt;

  factory OfflineSyncAction.fromJson(Map<String, dynamic> json) {
    return OfflineSyncAction(
      id: json['id'] as String,
      type: json['type'] as String,
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'payload': payload,
    'createdAt': createdAt.toIso8601String(),
  };
}

class OfflineSyncStore {
  OfflineSyncStore._();

  static final OfflineSyncStore instance = OfflineSyncStore._();

  static const String _queueKey = 'offline_sync_queue';
  static const String _restaurantsKey = 'offline_restaurants_cache';
  static const String _lastSyncKey = 'offline_last_sync_at';

  List<OfflineSyncAction>? _queueCache;
  List<Map<String, dynamic>>? _restaurantCache;

  Future<List<OfflineSyncAction>> loadQueue() async {
    if (_queueCache != null) return _queueCache!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_queueKey);
    if (raw == null || raw.isEmpty) {
      _queueCache = [];
      return _queueCache!;
    }
    final List<dynamic> decoded = json.decode(raw) as List<dynamic>;
    _queueCache = decoded
        .map((entry) => OfflineSyncAction.fromJson(entry as Map<String, dynamic>))
        .toList();
    return _queueCache!;
  }

  Future<void> enqueue({
    required String type,
    required Map<String, dynamic> payload,
  }) async {
    final queue = await loadQueue();
    queue.add(
      OfflineSyncAction(
        id: '${type}_${DateTime.now().millisecondsSinceEpoch}',
        type: type,
        payload: payload,
        createdAt: DateTime.now(),
      ),
    );
    await _persistQueue(queue);
  }

  Future<void> removeProcessed(Set<String> processedIds) async {
    final queue = await loadQueue();
    queue.removeWhere((entry) => processedIds.contains(entry.id));
    await _persistQueue(queue);
  }

  Future<void> saveRestaurantCache(List<Map<String, dynamic>> restaurants) async {
    _restaurantCache = restaurants;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_restaurantsKey, json.encode(restaurants));
    await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
  }

  Future<List<Map<String, dynamic>>> loadRestaurantCache() async {
    if (_restaurantCache != null) return _restaurantCache!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_restaurantsKey);
    if (raw == null || raw.isEmpty) {
      _restaurantCache = [];
      return _restaurantCache!;
    }
    final List<dynamic> decoded = json.decode(raw) as List<dynamic>;
    _restaurantCache = decoded
        .map((entry) => Map<String, dynamic>.from(entry as Map))
        .toList();
    return _restaurantCache!;
  }

  Future<DateTime?> loadLastSyncAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastSyncKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> _persistQueue(List<OfflineSyncAction> queue) async {
    _queueCache = queue;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _queueKey,
      json.encode(queue.map((entry) => entry.toJson()).toList()),
    );
  }
}
