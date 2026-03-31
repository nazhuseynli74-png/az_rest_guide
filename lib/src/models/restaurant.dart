import 'campaign.dart';
import 'menu_item.dart';
import 'review.dart';

class Restaurant {
  final String id;
  final String city;
  final String district;
  final String name;
  final String category;
  final String environment;
  final String description;
  final List<MenuItem> menu;
  final List<String> images;
  final String priceRange;
  final bool hasLiveMusic;
  final bool isOutdoor;
  final bool isOpen;
  final Map<String, bool> availability;
  final String address;
  final String phone;
  final String website;
  final String instagram;
  final String email;
  final double? latitude;
  final double? longitude;
  final String geohash;
  final double rating;
  final double averageRating;
  final int reviewCount;
  final Map<int, int> ratingCounts;
  final List<Review> reviews;
  final List<Campaign> campaigns;
  final String qrMenuUrl;
  final String openingTime;
  final String closingTime;
  final String openingHoursSummary;
  final List<String> searchKeywords;
  final bool isSponsored;
  final String sponsorshipTier;
  final String sponsorshipLabel;
  final String ownerId;
  final bool isActive;

  const Restaurant({
    required this.id,
    required this.city,
    required this.district,
    required this.name,
    required this.category,
    required this.environment,
    required this.description,
    required this.menu,
    required this.images,
    required this.priceRange,
    required this.hasLiveMusic,
    required this.isOutdoor,
    required this.isOpen,
    required this.availability,
    required this.address,
    required this.phone,
    required this.website,
    required this.instagram,
    required this.email,
    required this.openingTime,
    required this.closingTime,
    this.latitude,
    this.longitude,
    this.geohash = '',
    required this.rating,
    double? averageRating,
    required this.reviewCount,
    this.ratingCounts = const {1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
    required this.reviews,
    required this.campaigns,
    required this.qrMenuUrl,
    this.openingHoursSummary = '',
    this.searchKeywords = const [],
    this.isSponsored = false,
    this.sponsorshipTier = 'standard',
    this.sponsorshipLabel = '',
    this.ownerId = '',
    this.isActive = true,
  }) : averageRating = averageRating ?? rating;

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    final reviewsList =
        (json['reviews'] as List<dynamic>?)
            ?.map((entry) => Review.fromJson(entry as Map<String, dynamic>))
            .toList() ??
        const [];
    return Restaurant(
      id: json['id'] as String,
      city: json['city'] as String,
      district: json['district'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      environment: json['environment'] as String? ?? 'Ailəvi',
      description: json['description'] as String,
      menu: (json['menu'] as List<dynamic>)
          .map((item) => MenuItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      images:
          (json['images'] as List<dynamic>?)
              ?.map((entry) => entry as String)
              .toList() ??
          (json['imageUrls'] as List<dynamic>?)
              ?.map((entry) => entry as String)
              .toList() ??
          const [],
      priceRange: json['priceRange'] as String? ?? '25-40 AZN',
      hasLiveMusic: json['hasLiveMusic'] as bool? ?? false,
      isOutdoor: json['isOutdoor'] as bool? ?? false,
      isOpen: json['isOpen'] as bool? ?? true,
      availability:
          (json['availability'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, value as bool),
          ) ??
          const {},
      address: json['address'] as String,
      phone: json['phone'] as String,
      website: json['website'] as String? ?? '',
      instagram: json['instagram'] as String? ?? '',
      email: json['email'] as String,
      openingTime: json['openingTime'] as String? ?? '09:00',
      closingTime: json['closingTime'] as String? ?? '23:00',
      openingHoursSummary: json['openingHoursSummary'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      geohash: json['geohash'] as String? ?? '',
      reviews: reviewsList,
      searchKeywords: (json['searchKeywords'] as List<dynamic>?)
              ?.map((entry) => entry as String)
              .toList() ??
          const [],
      ratingCounts: ((json['ratingCounts'] as Map<String, dynamic>?) ?? const {})
          .map((key, value) => MapEntry(int.tryParse(key) ?? 0, (value as num).toInt()))
        ..remove(0),
      campaigns:
          (json['campaigns'] as List<dynamic>?)
              ?.map((entry) => Campaign.fromJson(entry as Map<String, dynamic>))
              .toList() ??
          const [],
      qrMenuUrl: json['qrMenuUrl'] as String? ?? '',
      isSponsored: json['isSponsored'] as bool? ?? false,
      sponsorshipTier: json['sponsorshipTier'] as String? ?? 'standard',
      sponsorshipLabel: json['sponsorshipLabel'] as String? ?? '',
      ownerId: json['ownerId'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? true,
      rating:
          (json['rating'] as num?)?.toDouble() ??
          _calculateAverage(reviewsList),
      averageRating:
          (json['averageRating'] as num?)?.toDouble() ??
          (json['rating'] as num?)?.toDouble() ??
          _calculateAverage(reviewsList),
      reviewCount: json['reviewCount'] as int? ?? reviewsList.length,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'city': city,
    'district': district,
    'name': name,
    'category': category,
    'environment': environment,
    'description': description,
    'menu': menu.map((item) => item.toJson()).toList(),
    'images': images,
    'priceRange': priceRange,
    'hasLiveMusic': hasLiveMusic,
    'isOutdoor': isOutdoor,
    'isOpen': isOpen,
    'availability': availability,
    'address': address,
    'phone': phone,
    'website': website,
    'instagram': instagram,
    'email': email,
    'qrMenuUrl': qrMenuUrl,
    'openingTime': openingTime,
    'closingTime': closingTime,
    'openingHoursSummary': openingHoursSummary,
    'latitude': latitude,
    'longitude': longitude,
    'geohash': geohash,
    'rating': rating,
    'averageRating': averageRating,
    'reviewCount': reviewCount,
    'ratingCounts': ratingCounts.map((key, value) => MapEntry('$key', value)),
    'searchKeywords': searchKeywords,
    'campaigns': campaigns.map((campaign) => campaign.toJson()).toList(),
    'reviews': reviews.map((review) => review.toJson()).toList(),
    'isSponsored': isSponsored,
    'sponsorshipTier': sponsorshipTier,
    'sponsorshipLabel': sponsorshipLabel,
    'ownerId': ownerId,
    'isActive': isActive,
  };

  Restaurant copyWith({
    String? id,
    String? city,
    String? district,
    String? name,
    String? category,
    String? environment,
    String? description,
    List<MenuItem>? menu,
    List<String>? images,
    String? priceRange,
    bool? hasLiveMusic,
    bool? isOutdoor,
    bool? isOpen,
    Map<String, bool>? availability,
    String? address,
    String? phone,
    String? website,
    String? instagram,
    String? email,
    double? latitude,
    double? longitude,
    String? geohash,
    double? rating,
    double? averageRating,
    int? reviewCount,
    Map<int, int>? ratingCounts,
    List<Review>? reviews,
    List<Campaign>? campaigns,
    String? qrMenuUrl,
    String? openingTime,
    String? closingTime,
    String? openingHoursSummary,
    List<String>? searchKeywords,
    bool? isSponsored,
    String? sponsorshipTier,
    String? sponsorshipLabel,
    String? ownerId,
    bool? isActive,
  }) {
    return Restaurant(
      id: id ?? this.id,
      city: city ?? this.city,
      district: district ?? this.district,
      name: name ?? this.name,
      category: category ?? this.category,
      environment: environment ?? this.environment,
      description: description ?? this.description,
      menu: menu ?? this.menu,
      images: images ?? this.images,
      priceRange: priceRange ?? this.priceRange,
      hasLiveMusic: hasLiveMusic ?? this.hasLiveMusic,
      isOutdoor: isOutdoor ?? this.isOutdoor,
      isOpen: isOpen ?? this.isOpen,
      availability: availability ?? this.availability,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      website: website ?? this.website,
      instagram: instagram ?? this.instagram,
      email: email ?? this.email,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      geohash: geohash ?? this.geohash,
      rating: rating ?? this.rating,
      averageRating: averageRating ?? this.averageRating,
      reviewCount: reviewCount ?? this.reviewCount,
      ratingCounts: ratingCounts ?? this.ratingCounts,
      reviews: reviews ?? this.reviews,
      campaigns: campaigns ?? this.campaigns,
      qrMenuUrl: qrMenuUrl ?? this.qrMenuUrl,
      openingTime: openingTime ?? this.openingTime,
      closingTime: closingTime ?? this.closingTime,
      openingHoursSummary: openingHoursSummary ?? this.openingHoursSummary,
      searchKeywords: searchKeywords ?? this.searchKeywords,
      isSponsored: isSponsored ?? this.isSponsored,
      sponsorshipTier: sponsorshipTier ?? this.sponsorshipTier,
      sponsorshipLabel: sponsorshipLabel ?? this.sponsorshipLabel,
      ownerId: ownerId ?? this.ownerId,
      isActive: isActive ?? this.isActive,
    );
  }

  static double _calculateAverage(List<Review> reviews) {
    if (reviews.isEmpty) return 0;
    final sum = reviews.fold<int>(0, (prev, review) => prev + review.rating);
    return sum / reviews.length;
  }
}
