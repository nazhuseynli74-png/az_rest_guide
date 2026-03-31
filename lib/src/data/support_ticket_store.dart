import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/support_ticket.dart';

class SupportTicketStore {
  SupportTicketStore._();

  static final SupportTicketStore instance = SupportTicketStore._();

  static const _storageKey = 'support_tickets';
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<SupportTicket>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final local = _readLocal(prefs);
    final user = _auth.currentUser;
    if (user == null) {
      return local;
    }
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('supportTickets')
          .orderBy('lastUpdatedAt', descending: true)
          .limit(200)
          .get();
      final remote = snapshot.docs.map((doc) {
        final data = _normalizeFirestoreMap(doc.data());
        data['id'] = data['id'] ?? doc.id;
        return SupportTicket.fromJson(data);
      }).toList();
      final merged = <String, SupportTicket>{};
      for (final ticket in remote) {
        merged[ticket.id] = ticket;
      }
      for (final ticket in local) {
        merged.putIfAbsent(ticket.id, () => ticket);
      }
      final items = merged.values.toList()
        ..sort(
          (a, b) => (b.lastUpdatedAt ?? b.createdAt).compareTo(
            a.lastUpdatedAt ?? a.createdAt,
          ),
        );
      await _persistLocal(items);
      return items;
    } catch (_) {
      return local;
    }
  }

  Future<void> add(SupportTicket ticket) async {
    final tickets = await load();
    tickets.insert(0, ticket);
    await _persist(tickets);
  }

  Future<void> update(SupportTicket ticket) async {
    final tickets = await load();
    final index = tickets.indexWhere((entry) => entry.id == ticket.id);
    if (index == -1) {
      tickets.insert(0, ticket);
    } else {
      tickets[index] = ticket;
    }
    await _persist(tickets);
  }

  Future<void> _persist(List<SupportTicket> tickets) async {
    await _persistLocal(tickets);
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      final batch = _firestore.batch();
      final collection = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('supportTickets');
      for (final ticket in tickets.take(200)) {
        batch.set(collection.doc(ticket.id), {
          ...ticket.toJson(),
          'userId': user.uid,
          'createdAt': Timestamp.fromDate(ticket.createdAt),
          'lastUpdatedAt': Timestamp.fromDate(
            ticket.lastUpdatedAt ?? ticket.createdAt,
          ),
          'conversation': ticket.conversation
              .map(
                (message) => {
                  ...message.toJson(),
                  'createdAt': Timestamp.fromDate(message.createdAt),
                },
              )
              .toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
    } catch (_) {
      // Keep local persistence even if remote sync fails.
    }
  }

  Future<void> _persistLocal(List<SupportTicket> tickets) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      json.encode(tickets.map((entry) => entry.toJson()).toList()),
    );
  }

  List<SupportTicket> _readLocal(SharedPreferences prefs) {
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      return <SupportTicket>[];
    }
    final decoded = json.decode(raw) as List<dynamic>;
    return decoded
        .map((entry) => SupportTicket.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Map<String, dynamic> _normalizeFirestoreMap(Map<String, dynamic> raw) {
    final normalized = <String, dynamic>{};
    for (final entry in raw.entries) {
      normalized[entry.key] = _normalizeValue(entry.value);
    }
    return normalized;
  }

  dynamic _normalizeValue(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toIso8601String();
    }
    if (value is Map<String, dynamic>) {
      final normalized = <String, dynamic>{};
      for (final entry in value.entries) {
        normalized[entry.key] = _normalizeValue(entry.value);
      }
      return normalized;
    }
    if (value is List) {
      return value.map(_normalizeValue).toList();
    }
    return value;
  }
}
