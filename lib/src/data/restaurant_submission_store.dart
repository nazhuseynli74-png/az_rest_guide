import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/restaurant.dart';

class RestaurantSubmission {
  final String id;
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
  final String status;
  final DateTime? reviewedAt;
  final String reviewedBy;
  final String reviewNote;
  final DateTime createdAt;

  const RestaurantSubmission({
    this.id = '',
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
    this.status = 'pending',
    this.reviewedAt,
    this.reviewedBy = '',
    this.reviewNote = '',
    required this.createdAt,
  });

  factory RestaurantSubmission.fromJson(Map<String, dynamic> json) =>
      RestaurantSubmission(
        id: json['id'] as String? ?? '',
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
        status: json['status'] as String? ?? 'pending',
        reviewedAt: json['reviewedAt'] == null
            ? null
            : DateTime.parse(json['reviewedAt'] as String),
        reviewedBy: json['reviewedBy'] as String? ?? '',
        reviewNote: json['reviewNote'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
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
    'status': status,
    'reviewedAt': reviewedAt?.toIso8601String(),
    'reviewedBy': reviewedBy,
    'reviewNote': reviewNote,
    'createdAt': createdAt.toIso8601String(),
  };

  RestaurantSubmission copyWith({
    String? id,
    String? restaurant,
    String? city,
    String? category,
    String? phone,
    String? email,
    String? address,
    String? openingTime,
    String? closingTime,
    String? qrMenuUrl,
    String? website,
    String? instagram,
    double? latitude,
    double? longitude,
    String? status,
    DateTime? reviewedAt,
    String? reviewedBy,
    String? reviewNote,
    DateTime? createdAt,
  }) {
    return RestaurantSubmission(
      id: id ?? this.id,
      restaurant: restaurant ?? this.restaurant,
      city: city ?? this.city,
      category: category ?? this.category,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      openingTime: openingTime ?? this.openingTime,
      closingTime: closingTime ?? this.closingTime,
      qrMenuUrl: qrMenuUrl ?? this.qrMenuUrl,
      website: website ?? this.website,
      instagram: instagram ?? this.instagram,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      status: status ?? this.status,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewNote: reviewNote ?? this.reviewNote,
      createdAt: createdAt ?? this.createdAt,
    );
  }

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
      isActive: true,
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
    final normalized = submission.id.isEmpty
        ? submission.copyWith(
            id:
                '${submission.restaurant.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-')}-${submission.createdAt.millisecondsSinceEpoch}',
          )
        : submission;
    submissions.removeWhere((item) => _sameSubmission(item, normalized));
    submissions.insert(0, normalized);
    await _persist(submissions);
  }

  Future<void> update(RestaurantSubmission submission) async {
    final submissions = await load();
    final index = submissions.indexWhere((item) => _sameSubmission(item, submission));
    if (index == -1) {
      submissions.insert(0, submission);
    } else {
      submissions[index] = submission;
    }
    await _persist(submissions);
  }

  Future<void> remove(String submissionId) async {
    final submissions = await load();
    submissions.removeWhere((item) => item.id == submissionId);
    await _persist(submissions);
  }

  bool _sameSubmission(RestaurantSubmission left, RestaurantSubmission right) {
    if (left.id.isNotEmpty && right.id.isNotEmpty) {
      return left.id == right.id;
    }
    return left.createdAt == right.createdAt &&
        left.restaurant == right.restaurant &&
        left.city == right.city;
  }

  Future<void> _persist(List<RestaurantSubmission> submissions) async {
    _cache = submissions;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      json.encode(submissions.map((item) => item.toJson()).toList()),
    );
  }
}
