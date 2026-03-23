import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../notifications/notification_service.dart';

class LoyaltyEntry {
  const LoyaltyEntry({
    required this.action,
    required this.points,
    required this.createdAt,
  });

  final String action;
  final int points;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'action': action,
        'points': points,
        'createdAt': createdAt.toIso8601String(),
      };

  factory LoyaltyEntry.fromJson(Map<String, dynamic> json) => LoyaltyEntry(
        action: json['action'] as String,
        points: json['points'] as int,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class LoyaltyState {
  const LoyaltyState({
    required this.points,
    required this.entries,
    required this.coupons,
    required this.redemptions,
  });

  final int points;
  final List<LoyaltyEntry> entries;
  final List<LoyaltyCoupon> coupons;
  final List<LoyaltyRedemption> redemptions;
}

class LoyaltyCoupon {
  const LoyaltyCoupon({
    required this.code,
    required this.title,
    required this.requiredPoints,
    required this.claimed,
    required this.description,
  });

  final String code;
  final String title;
  final int requiredPoints;
  final bool claimed;
  final String description;

  Map<String, dynamic> toJson() => {
        'code': code,
        'title': title,
        'requiredPoints': requiredPoints,
        'claimed': claimed,
        'description': description,
      };

  factory LoyaltyCoupon.fromJson(Map<String, dynamic> json) => LoyaltyCoupon(
        code: json['code'] as String,
        title: json['title'] as String,
        requiredPoints: json['requiredPoints'] as int,
        claimed: json['claimed'] as bool? ?? false,
        description: json['description'] as String? ?? '',
      );

  LoyaltyCoupon copyWith({bool? claimed}) => LoyaltyCoupon(
        code: code,
        title: title,
        requiredPoints: requiredPoints,
        claimed: claimed ?? this.claimed,
        description: description,
      );
}

class LoyaltyRedemption {
  const LoyaltyRedemption({
    required this.code,
    required this.title,
    required this.redeemedAt,
  });

  final String code;
  final String title;
  final DateTime redeemedAt;

  Map<String, dynamic> toJson() => {
        'code': code,
        'title': title,
        'redeemedAt': redeemedAt.toIso8601String(),
      };

  factory LoyaltyRedemption.fromJson(Map<String, dynamic> json) =>
      LoyaltyRedemption(
        code: json['code'] as String,
        title: json['title'] as String,
        redeemedAt: DateTime.parse(json['redeemedAt'] as String),
      );
}

class LoyaltyStore {
  LoyaltyStore._();

  static final LoyaltyStore instance = LoyaltyStore._();

  static const _pointsKey = 'loyalty_points';
  static const _entriesKey = 'loyalty_entries';
  static const _couponsKey = 'loyalty_coupons';
  static const _redemptionsKey = 'loyalty_redemptions';

  LoyaltyState? _cache;

  Future<LoyaltyState> load() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    final points = prefs.getInt(_pointsKey) ?? 0;
    final rawEntries = prefs.getString(_entriesKey);
    final entries = rawEntries == null
        ? <LoyaltyEntry>[]
        : (json.decode(rawEntries) as List<dynamic>)
            .map((item) => LoyaltyEntry.fromJson(item as Map<String, dynamic>))
            .toList();
    final rawCoupons = prefs.getString(_couponsKey);
    final coupons = rawCoupons == null
        ? _defaultCoupons()
        : (json.decode(rawCoupons) as List<dynamic>)
            .map((item) => LoyaltyCoupon.fromJson(item as Map<String, dynamic>))
            .toList();
    final rawRedemptions = prefs.getString(_redemptionsKey);
    final redemptions = rawRedemptions == null
        ? <LoyaltyRedemption>[]
        : (json.decode(rawRedemptions) as List<dynamic>)
            .map(
              (item) => LoyaltyRedemption.fromJson(item as Map<String, dynamic>),
            )
            .toList();
    return _cache = LoyaltyState(
      points: points,
      entries: entries,
      coupons: coupons,
      redemptions: redemptions,
    );
  }

  Future<LoyaltyState> award({
    required String action,
    required int points,
  }) async {
    final current = await load();
    final updatedEntries = [
      LoyaltyEntry(action: action, points: points, createdAt: DateTime.now()),
      ...current.entries,
    ].take(20).toList();
    final total = current.points + points;
    final coupons = _unlockCoupons(current.coupons, total);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pointsKey, total);
    await prefs.setString(
      _entriesKey,
      json.encode(updatedEntries.map((entry) => entry.toJson()).toList()),
    );
    await prefs.setString(
      _couponsKey,
      json.encode(coupons.map((coupon) => coupon.toJson()).toList()),
    );
    await NotificationService.instance.showLoyaltyNotification(
      action: action,
      points: points,
    );
    return _cache = LoyaltyState(
      points: total,
      entries: updatedEntries,
      coupons: coupons,
      redemptions: current.redemptions,
    );
  }

  Future<LoyaltyState> claimCoupon(String code) async {
    final current = await load();
    final claimedCoupon =
        current.coupons.firstWhere((coupon) => coupon.code == code);
    final updatedCoupons = current.coupons
        .map(
          (coupon) =>
              coupon.code == code ? coupon.copyWith(claimed: true) : coupon,
        )
        .toList();
    final updatedRedemptions = [
      LoyaltyRedemption(
        code: claimedCoupon.code,
        title: claimedCoupon.title,
        redeemedAt: DateTime.now(),
      ),
      ...current.redemptions,
    ].take(20).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _couponsKey,
      json.encode(updatedCoupons.map((coupon) => coupon.toJson()).toList()),
    );
    await prefs.setString(
      _redemptionsKey,
      json.encode(updatedRedemptions.map((item) => item.toJson()).toList()),
    );
    return _cache = LoyaltyState(
      points: current.points,
      entries: current.entries,
      coupons: updatedCoupons,
      redemptions: updatedRedemptions,
    );
  }

  List<LoyaltyCoupon> _defaultCoupons() {
    return const [
      LoyaltyCoupon(
        code: 'WELCOME5',
        title: '5% endirim kuponu',
        requiredPoints: 40,
        claimed: false,
        description: 'İlk sifariş və ya masa rezervasiyası üçün uyğundur.',
      ),
      LoyaltyCoupon(
        code: 'DINNER10',
        title: '10% dinner kuponu',
        requiredPoints: 80,
        claimed: false,
        description: 'Axşam yeməyi hesabında istifadə edilə bilər.',
      ),
      LoyaltyCoupon(
        code: 'VIP15',
        title: '15% VIP kuponu',
        requiredPoints: 150,
        claimed: false,
        description: 'VIP status üçün premium endirim kuponu.',
      ),
    ];
  }

  List<LoyaltyCoupon> _unlockCoupons(List<LoyaltyCoupon> coupons, int points) {
    return coupons
        .map(
          (coupon) =>
              points >= coupon.requiredPoints ? coupon : coupon.copyWith(claimed: false),
        )
        .toList();
  }
}
