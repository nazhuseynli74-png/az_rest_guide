import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/reservation_record.dart';

class ReservationStore {
  ReservationStore._();

  static final ReservationStore instance = ReservationStore._();

  static const _key = 'reservation_records';

  List<ReservationRecord>? _cache;

  Future<List<ReservationRecord>> load() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      _cache = [];
      return _cache!;
    }
    final decoded = json.decode(raw) as List<dynamic>;
    _cache = decoded
        .map((entry) => ReservationRecord.fromJson(entry as Map<String, dynamic>))
        .toList();
    return _cache!;
  }

  Future<void> add(ReservationRecord reservation) async {
    final items = await load();
    items.insert(0, reservation);
    await _persist(items);
  }

  Future<void> updateStatus(String reservationId, String status) async {
    final items = await load();
    final index = items.indexWhere((item) => item.id == reservationId);
    if (index == -1) return;
    items[index] = items[index].copyWith(
      status: status,
      checkedInAt: status == 'checked_in' ? DateTime.now() : items[index].checkedInAt,
    );
    await _persist(items);
  }

  Future<void> _persist(List<ReservationRecord> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      json.encode(items.map((entry) => entry.toJson()).toList()),
    );
  }
}
