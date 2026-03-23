import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'loyalty_store.dart';
import '../utils/app_exception.dart';

class GrowthProfile {
  const GrowthProfile({
    required this.preferredCity,
    required this.interests,
    required this.referralCode,
    required this.usedPromoCodes,
    required this.usedReferralCodes,
    required this.shareCount,
    required this.onboardingCompleted,
  });

  final String preferredCity;
  final List<String> interests;
  final String referralCode;
  final List<String> usedPromoCodes;
  final List<String> usedReferralCodes;
  final int shareCount;
  final bool onboardingCompleted;

  factory GrowthProfile.empty() {
    return const GrowthProfile(
      preferredCity: '',
      interests: <String>[],
      referralCode: '',
      usedPromoCodes: <String>[],
      usedReferralCodes: <String>[],
      shareCount: 0,
      onboardingCompleted: false,
    );
  }

  GrowthProfile copyWith({
    String? preferredCity,
    List<String>? interests,
    String? referralCode,
    List<String>? usedPromoCodes,
    List<String>? usedReferralCodes,
    int? shareCount,
    bool? onboardingCompleted,
  }) {
    return GrowthProfile(
      preferredCity: preferredCity ?? this.preferredCity,
      interests: interests ?? this.interests,
      referralCode: referralCode ?? this.referralCode,
      usedPromoCodes: usedPromoCodes ?? this.usedPromoCodes,
      usedReferralCodes: usedReferralCodes ?? this.usedReferralCodes,
      shareCount: shareCount ?? this.shareCount,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'preferredCity': preferredCity,
        'interests': interests,
        'referralCode': referralCode,
        'usedPromoCodes': usedPromoCodes,
        'usedReferralCodes': usedReferralCodes,
        'shareCount': shareCount,
        'onboardingCompleted': onboardingCompleted,
      };

  factory GrowthProfile.fromJson(Map<String, dynamic> json) {
    return GrowthProfile(
      preferredCity: json['preferredCity'] as String? ?? '',
      interests: ((json['interests'] as List<dynamic>?) ?? const <dynamic>[])
          .map((item) => item.toString())
          .toList(),
      referralCode: json['referralCode'] as String? ?? '',
      usedPromoCodes:
          ((json['usedPromoCodes'] as List<dynamic>?) ?? const <dynamic>[])
              .map((item) => item.toString())
              .toList(),
      usedReferralCodes:
          ((json['usedReferralCodes'] as List<dynamic>?) ?? const <dynamic>[])
              .map((item) => item.toString())
              .toList(),
      shareCount: json['shareCount'] as int? ?? 0,
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
    );
  }
}

class GrowthStore {
  GrowthStore._();

  static final GrowthStore instance = GrowthStore._();

  static const _profileKey = 'growth_profile_v1';
  static const _cloudField = 'growthProfile';
  static const Map<String, int> _promoRewards = <String, int>{
    'WELCOME10': 10,
    'DINNER15': 15,
    'GARCON20': 20,
  };

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  GrowthProfile? _cache;

  Future<GrowthProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    final user = _auth.currentUser;
    if (_cache != null && user == null) return _cache!;
    final raw = prefs.getString(_profileKey);
    var profile = raw == null
        ? GrowthProfile.empty()
        : GrowthProfile.fromJson(json.decode(raw) as Map<String, dynamic>);
    if (user != null) {
      try {
        final doc = await _firestore.collection('users').doc(user.uid).get();
        final remote = _readRemote(doc.data());
        profile = _mergeProfiles(profile, remote);
        await _save(profile, writeRemote: false);
      } catch (_) {
        // Local fallback is enough for this flow.
      }
    }
    if (profile.referralCode.isNotEmpty) {
      return _cache = profile;
    }
    final withCode = profile.copyWith(referralCode: _generateReferralCode());
    await _persistProfile(withCode);
    return withCode;
  }

  Future<GrowthProfile> saveOnboarding({
    required String preferredCity,
    required List<String> interests,
  }) async {
    final current = await load();
    final next = current.copyWith(
      preferredCity: preferredCity,
      interests: interests,
      onboardingCompleted: true,
      referralCode:
          current.referralCode.isEmpty ? _generateReferralCode() : current.referralCode,
    );
    await _persistProfile(next);
    return next;
  }

  Future<GrowthProfile> trackShare({required String shareType}) async {
    final current = await load();
    final next = current.copyWith(shareCount: current.shareCount + 1);
    await _persistProfile(next);
    if (next.shareCount == 1 || next.shareCount % 3 == 0) {
      await LoyaltyStore.instance.award(
        action: '$shareType paylaşımı',
        points: 5,
      );
    }
    return next;
  }

  Future<String> applyPromoCode(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      throw const AppException('Promo kod daxil edin.');
    }
    final reward = _promoRewards[normalized];
    if (reward == null) {
      throw const AppException('Promo kod tapılmadı.');
    }
    final current = await load();
    if (current.usedPromoCodes.contains(normalized)) {
      throw const AppException('Bu promo kod artıq istifadə olunub.');
    }
    final next = current.copyWith(
      usedPromoCodes: <String>[...current.usedPromoCodes, normalized],
    );
    await _persistProfile(next);
    await LoyaltyStore.instance.award(
      action: 'Promo kod: $normalized',
      points: reward,
    );
    return '$normalized tətbiq olundu. +$reward xal qazandın.';
  }

  Future<String> redeemReferralCode(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      throw const AppException('Dəvət kodu daxil edin.');
    }
    final current = await load();
    if (normalized == current.referralCode) {
      throw const AppException('Öz dəvət kodunu istifadə edə bilməzsən.');
    }
    if (current.usedReferralCodes.contains(normalized)) {
      throw const AppException('Bu dəvət kodu artıq istifadə olunub.');
    }
    final next = current.copyWith(
      usedReferralCodes: <String>[...current.usedReferralCodes, normalized],
    );
    await _persistProfile(next);
    await LoyaltyStore.instance.award(
      action: 'Dəvət kodu istifadə edildi',
      points: 15,
    );
    return 'Dəvət kodu aktiv oldu. +15 xal qazandın.';
  }

  Future<void> _persistProfile(GrowthProfile profile) async {
    await _save(
      profile,
      writeRemote: true,
    );
  }

  Future<void> _save(
    GrowthProfile profile, {
    required bool writeRemote,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, json.encode(profile.toJson()));
    _cache = profile;
    final user = _auth.currentUser;
    if (writeRemote && user != null) {
      try {
        await _firestore.collection('users').doc(user.uid).set({
          _cloudField: profile.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {
        // Keep local state even if remote sync fails.
      }
    }
  }

  String _generateReferralCode() {
    final now = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    return 'GARCON-${now.substring(now.length - 6).toUpperCase()}';
  }

  GrowthProfile _readRemote(Map<String, dynamic>? data) {
    final raw = data?[_cloudField];
    if (raw is! Map<String, dynamic>) {
      return GrowthProfile.empty();
    }
    return GrowthProfile.fromJson(raw);
  }

  GrowthProfile _mergeProfiles(GrowthProfile local, GrowthProfile remote) {
    return GrowthProfile(
      preferredCity: remote.preferredCity.isNotEmpty
          ? remote.preferredCity
          : local.preferredCity,
      interests: remote.interests.isNotEmpty ? remote.interests : local.interests,
      referralCode: remote.referralCode.isNotEmpty
          ? remote.referralCode
          : local.referralCode,
      usedPromoCodes: {
        ...local.usedPromoCodes,
        ...remote.usedPromoCodes,
      }.toList(),
      usedReferralCodes: {
        ...local.usedReferralCodes,
        ...remote.usedReferralCodes,
      }.toList(),
      shareCount: remote.shareCount > local.shareCount
          ? remote.shareCount
          : local.shareCount,
      onboardingCompleted:
          local.onboardingCompleted || remote.onboardingCompleted,
    );
  }
}
