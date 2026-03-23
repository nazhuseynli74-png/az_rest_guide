import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/restaurant.dart';

class RestaurantSubmission {
  final String restaurant;
  final String city;
  final String category;
  final String phone;
  final String email;
  final String address;
  final String openingTime;
  final String closingTime;
  final String qrMenuUrl;
  final String website;
  final String instagram;
  final double? latitude;
  final double? longitude;
  final DateTime createdAt;

  const RestaurantSubmission({
    required this.restaurant,
    required this.city,
    required this.category,
    required this.phone,
    required this.email,
    required this.address,
    required this.openingTime,
    required this.closingTime,
    required this.qrMenuUrl,
    this.website = '',
    this.instagram = '',
    this.latitude,
    this.longitude,
    required this.createdAt,
  });

  factory RestaurantSubmission.fromJson(Map<String, dynamic> json) =>
      RestaurantSubmission(
        restaurant: json['restaurant'] as String,
        city: json['city'] as String,
        category: json['category'] as String,
        phone: json['phone'] as String? ?? '',
        email: json['email'] as String? ?? '',
        address: json['address'] as String? ?? '',
        openingTime: json['openingTime'] as String? ?? '09:00',
        closingTime: json['closingTime'] as String? ?? '23:00',
        qrMenuUrl: json['qrMenuUrl'] as String? ?? '',
        website: json['website'] as String? ?? '',
        instagram: json['instagram'] as String? ?? '',
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  Map<String, dynamic> toJson() => {
    'restaurant': restaurant,
    'city': city,
    'category': category,
    'phone': phone,
    'email': email,
    'address': address,
    'openingTime': openingTime,
    'closingTime': closingTime,
    'qrMenuUrl': qrMenuUrl,
    'website': website,
    'instagram': instagram,
    'latitude': latitude,
    'longitude': longitude,
    'createdAt': createdAt.toIso8601String(),
  };

  Restaurant toRestaurant() {
    final contact = phone.isNotEmpty
        ? phone
        : (email.isNotEmpty ? email : 'N/A');
    final resolvedAddress = address.isNotEmpty ? address : city;
    final id =
        '${restaurant.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-')}-${createdAt.millisecondsSinceEpoch}';
    return Restaurant(
      id: id,
      city: city,
      district: 'Bilinmir',
      name: restaurant,
      category: category,
      description:
          'Restoran sahibi tərəfindən ${createdAt.toIso8601String()} tarixində əlavə edilib.',
      menu: const [],
      images: const [],
      environment: 'Ailəvi',
      priceRange: '25-40 AZN',
      hasLiveMusic: false,
      isOutdoor: false,
      isOpen: true,
      availability: const {},
      address: resolvedAddress,
      phone: phone.isNotEmpty ? phone : contact,
      website: website,
      instagram: instagram,
      email: email.isNotEmpty ? email : contact,
      openingTime: openingTime.isNotEmpty ? openingTime : '09:00',
      closingTime: closingTime.isNotEmpty ? closingTime : '23:00',
      qrMenuUrl: qrMenuUrl.isNotEmpty ? qrMenuUrl : '',
      latitude: latitude,
      longitude: longitude,
      campaigns: const [],
      rating: 0.0,
      reviewCount: 0,
      reviews: const [],
    );
  }
}

class RestaurantSubmissionStore {
  RestaurantSubmissionStore._();

  static final RestaurantSubmissionStore instance =
      RestaurantSubmissionStore._();

  static const String _storageKey = 'restaurant_submissions';

  List<RestaurantSubmission>? _cache;

  Future<List<RestaurantSubmission>> load() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return _cache = [];
    final List<dynamic> decoded = json.decode(raw) as List<dynamic>;
    _cache = decoded
        .map(
          (entry) =>
              RestaurantSubmission.fromJson(entry as Map<String, dynamic>),
        )
        .toList();
    return _cache!;
  }

  Future<void> add(RestaurantSubmission submission) async {
    final submissions = await load();
    submissions.insert(0, submission);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      json.encode(submissions.map((item) => item.toJson()).toList()),
    );
  }
}
