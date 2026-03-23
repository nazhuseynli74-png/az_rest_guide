import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesStore {
  FavoritesStore._();

  static final FavoritesStore instance = FavoritesStore._();

  static const String _key = 'favorite_restaurants';
  static const String _cloudField = 'favoriteRestaurantIds';

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Set<String>? _cache;
  String? _cachedUserId;

  Future<Set<String>> load() async {
    final user = _auth.currentUser;
    if (_cache != null && _cachedUserId == user?.uid) {
      return _cache!;
    }

    final local = await _loadLocal();
    if (user == null) {
      _cachedUserId = null;
      _cache = local;
      return _cache!;
    }

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      final remote = _readRemoteFavorites(doc.data());
      final merged = {...local, ...remote};

      if (!_setEquals(merged, remote)) {
        await _writeRemote(user.uid, merged);
      }
      if (!_setEquals(merged, local)) {
        await _saveLocal(merged);
      }

      _cachedUserId = user.uid;
      _cache = merged;
      return _cache!;
    } on FirebaseException catch (error, stackTrace) {
      debugPrint('Favorites cloud load failed: ${error.code} ${error.message}');
      debugPrintStack(stackTrace: stackTrace);
      _cachedUserId = user.uid;
      _cache = local;
      return _cache!;
    }
  }

  Future<void> toggle(String id) async {
    final user = _auth.currentUser;
    final favorites = {...await load()};
    if (favorites.contains(id)) {
      favorites.remove(id);
    } else {
      favorites.add(id);
    }

    _cache = favorites;
    _cachedUserId = user?.uid;
    await _saveLocal(favorites);

    if (user != null) {
      try {
        await _writeRemote(user.uid, favorites);
        await _firestore.collection('users').doc(user.uid).collection('activity').add({
          'type': 'favorite',
          'detail': 'restaurant:$id action:${favorites.contains(id) ? 'added' : 'removed'}',
          'createdAt': FieldValue.serverTimestamp(),
        });
      } on FirebaseException catch (error, stackTrace) {
        debugPrint('Favorites cloud toggle failed: ${error.code} ${error.message}');
        debugPrintStack(stackTrace: stackTrace);
      }
    }
  }

  Future<Set<String>> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      return <String>{};
    }
    final List<dynamic> decoded = json.decode(raw) as List<dynamic>;
    return decoded.map((item) => item as String).toSet();
  }

  Future<void> _saveLocal(Set<String> favorites) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, json.encode(favorites.toList()));
  }

  Set<String> _readRemoteFavorites(Map<String, dynamic>? data) {
    final raw = data?[_cloudField];
    if (raw is! List) {
      return <String>{};
    }
    return raw.whereType<String>().toSet();
  }

  Future<void> _writeRemote(String userId, Set<String> favorites) {
    final userRef = _firestore.collection('users').doc(userId);
    return userRef.set({
      _cloudField: favorites.toList(),
      'favoritesCount': favorites.length,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  bool _setEquals(Set<String> a, Set<String> b) {
    if (a.length != b.length) return false;
    for (final item in a) {
      if (!b.contains(item)) return false;
    }
    return true;
  }
}
