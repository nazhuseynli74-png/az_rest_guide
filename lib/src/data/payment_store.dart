import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/payment_record.dart';

class PaymentStore {
  PaymentStore._();

  static final PaymentStore instance = PaymentStore._();

  static const String _storageKey = 'payment_records';

  List<PaymentRecord>? _cache;

  Future<List<PaymentRecord>> load() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      _cache = [];
      return _cache!;
    }
    final List<dynamic> decoded = json.decode(raw) as List<dynamic>;
    _cache = decoded
        .map((entry) => PaymentRecord.fromJson(entry as Map<String, dynamic>))
        .toList();
    return _cache!;
  }

  Future<void> add(PaymentRecord record) async {
    final payments = await load();
    payments.insert(0, record);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      json.encode(payments.map((entry) => entry.toJson()).toList()),
    );
  }

  Future<void> update(PaymentRecord record) async {
    final payments = await load();
    final index = payments.indexWhere((entry) => entry.id == record.id);
    if (index == -1) {
      payments.insert(0, record);
    } else {
      payments[index] = record;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      json.encode(payments.map((entry) => entry.toJson()).toList()),
    );
  }
}
