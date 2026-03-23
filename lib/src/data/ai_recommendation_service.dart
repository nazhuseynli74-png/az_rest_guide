import 'dart:math';

import 'package:geolocator/geolocator.dart';

import '../models/restaurant.dart';

class RecommendationContext {
  const RecommendationContext({
    this.city,
    this.recentViewedIds = const <String>{},
    this.preferredCategories = const <String>{},
    this.excludedRestaurantIds = const <String>{},
  });

  final String? city;
  final Set<String> recentViewedIds;
  final Set<String> preferredCategories;
  final Set<String> excludedRestaurantIds;
}

class RecommendedRestaurant {
  const RecommendedRestaurant({
    required this.restaurant,
    required this.reasons,
  });

  final Restaurant restaurant;
  final List<String> reasons;
}

class AiRecommendationService {
  AiRecommendationService._();

  static final AiRecommendationService instance = AiRecommendationService._();

  List<Restaurant> recommend({
    required List<Restaurant> restaurants,
    Set<String> favoriteIds = const {},
    Position? currentPosition,
    RecommendationContext context = const RecommendationContext(),
    int limit = 5,
  }) {
    return explainRecommendations(
      restaurants: restaurants,
      favoriteIds: favoriteIds,
      currentPosition: currentPosition,
      context: context,
      limit: limit,
    ).map((entry) => entry.restaurant).toList();
  }

  List<RecommendedRestaurant> explainRecommendations({
    required List<Restaurant> restaurants,
    Set<String> favoriteIds = const {},
    Position? currentPosition,
    RecommendationContext context = const RecommendationContext(),
    int limit = 5,
  }) {
    if (restaurants.isEmpty || limit <= 0) return [];
    final favoriteCategories = <String>{};
    final favoriteEnvironments = <String>{};
    for (final restaurant in restaurants) {
      if (!favoriteIds.contains(restaurant.id)) continue;
      favoriteCategories.add(restaurant.category.toLowerCase());
      favoriteEnvironments.add(restaurant.environment.toLowerCase());
    }

    final scored = restaurants
        .where((restaurant) => !context.excludedRestaurantIds.contains(restaurant.id))
        .map(
          (restaurant) => MapEntry(
            restaurant,
            _score(
              restaurant,
              favoriteCategories: favoriteCategories,
              favoriteEnvironments: favoriteEnvironments,
              currentPosition: currentPosition,
              context: context,
            ),
          ),
        )
        .toList();
    scored.sort((a, b) => b.value.compareTo(a.value));
    final picks = _diversify(scored, limit);
    return picks
        .map(
          (restaurant) => RecommendedRestaurant(
            restaurant: restaurant,
            reasons: _buildReasons(
              restaurant,
              favoriteCategories: favoriteCategories,
              favoriteEnvironments: favoriteEnvironments,
              currentPosition: currentPosition,
              context: context,
            ),
          ),
        )
        .toList();
  }

  double _score(
    Restaurant restaurant, {
    required Set<String> favoriteCategories,
    required Set<String> favoriteEnvironments,
    Position? currentPosition,
    required RecommendationContext context,
  }) {
    var score = 0.0;
    score += restaurant.rating * 20;
    score += restaurant.reviewCount.toDouble();

    if (favoriteCategories.contains(restaurant.category.toLowerCase())) {
      score += 15;
    }
    if (favoriteEnvironments.contains(restaurant.environment.toLowerCase())) {
      score += 10;
    }
    if (context.preferredCategories.contains(restaurant.category.toLowerCase())) {
      score += 12;
    }
    if (context.city != null &&
        context.city!.isNotEmpty &&
        restaurant.city.toLowerCase() == context.city!.toLowerCase()) {
      score += 9;
    }
    if (context.recentViewedIds.contains(restaurant.id)) {
      score += 6;
    }
    if (restaurant.isOpen) score += 7;
    if (_isOpenNow(restaurant)) score += 8;
    if (restaurant.hasLiveMusic) score += 4;
    if (restaurant.isOutdoor) score += 3;
    if (restaurant.isSponsored) {
      score += restaurant.sponsorshipTier == 'gold' ? 5 : 3;
    }
    score += min(restaurant.campaigns.length * 1.5, 4.0);
    score += _reviewRecencyScore(restaurant);

    final openSlots = restaurant.availability.values
        .where((available) => available)
        .length;
    score += min(openSlots.toDouble(), 3.0);

    score += _distanceScore(currentPosition, restaurant);
    return score;
  }

  List<Restaurant> _diversify(List<MapEntry<Restaurant, double>> scored, int limit) {
    final selected = <Restaurant>[];
    final usedCategories = <String, int>{};
    final pool = List<MapEntry<Restaurant, double>>.from(scored);

    while (pool.isNotEmpty && selected.length < limit) {
      MapEntry<Restaurant, double>? best;
      var bestAdjusted = double.negativeInfinity;
      for (final entry in pool) {
        final categoryKey = entry.key.category.toLowerCase();
        final penalty = (usedCategories[categoryKey] ?? 0) * 8.0;
        final adjusted = entry.value - penalty;
        if (adjusted > bestAdjusted) {
          bestAdjusted = adjusted;
          best = entry;
        }
      }
      if (best == null) break;
      selected.add(best.key);
      final categoryKey = best.key.category.toLowerCase();
      usedCategories[categoryKey] = (usedCategories[categoryKey] ?? 0) + 1;
      pool.remove(best);
    }

    return selected;
  }

  double _distanceScore(Position? position, Restaurant restaurant) {
    if (position == null ||
        restaurant.latitude == null ||
        restaurant.longitude == null) {
      return 0;
    }
    final meters = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      restaurant.latitude!,
      restaurant.longitude!,
    );
    if (meters > 30000) return 0;
    return max(0, (30000 - meters) / 1000);
  }

  double _reviewRecencyScore(Restaurant restaurant) {
    if (restaurant.reviews.isEmpty) return 0;
    final latest = restaurant.reviews
        .map((review) => review.createdAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final ageInDays = DateTime.now().difference(latest).inDays;
    if (ageInDays <= 7) return 6;
    if (ageInDays <= 30) return 4;
    if (ageInDays <= 90) return 2;
    return 0;
  }

  List<String> _buildReasons(
    Restaurant restaurant, {
    required Set<String> favoriteCategories,
    required Set<String> favoriteEnvironments,
    Position? currentPosition,
    required RecommendationContext context,
  }) {
    final reasons = <String>[];

    if (_isOpenNow(restaurant)) {
      reasons.add('Indi açıqdır');
    } else if (restaurant.isOpen) {
      reasons.add('Bu gün açıqdır');
    }

    final distanceReason = _distanceReason(currentPosition, restaurant);
    if (distanceReason != null) {
      reasons.add(distanceReason);
    }

    if (restaurant.hasLiveMusic) {
      reasons.add('Canlı musiqi var');
    }

    if (_isBudgetFriendly(restaurant)) {
      reasons.add('Büdcənə uyğundur');
    }

    if (_isRomantic(restaurant)) {
      reasons.add('Romantik atmosferdir');
    }

    if (favoriteCategories.contains(restaurant.category.toLowerCase())) {
      reasons.add('Sevdiyin mətbəxə uyğundur');
    }

    if (favoriteEnvironments.contains(restaurant.environment.toLowerCase())) {
      reasons.add('Sevdiyin atmosferə bənzəyir');
    }

    if (context.preferredCategories.contains(restaurant.category.toLowerCase())) {
      reasons.add('Seçdiyin kateqoriyaya uyğundur');
    }

    if (context.city != null &&
        context.city!.isNotEmpty &&
        restaurant.city.toLowerCase() == context.city!.toLowerCase()) {
      reasons.add('${restaurant.city} üçün yaxşı seçimdir');
    }

    if (restaurant.averageRating >= 4.5 && restaurant.reviewCount >= 8) {
      reasons.add('Yüksək reytinq alıb');
    } else if (restaurant.reviewCount >= 20) {
      reasons.add('Populyar seçimdir');
    }

    if (restaurant.campaigns.isNotEmpty) {
      reasons.add('Hazır kampaniya var');
    }

    if (restaurant.isOutdoor) {
      reasons.add('Açıq hava seçimi var');
    }

    return reasons.take(3).toList();
  }

  String? _distanceReason(Position? position, Restaurant restaurant) {
    if (position == null ||
        restaurant.latitude == null ||
        restaurant.longitude == null) {
      return null;
    }
    final meters = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      restaurant.latitude!,
      restaurant.longitude!,
    );
    if (meters <= 1200) return 'Sənə yaxındır';
    if (meters <= 4000) return 'Uzaq deyil';
    return null;
  }

  bool _isBudgetFriendly(Restaurant restaurant) {
    final price = restaurant.priceRange.replaceAll(' ', '');
    return price == '\$' || price == '\$\$';
  }

  bool _isRomantic(Restaurant restaurant) {
    final category = restaurant.category.toLowerCase();
    final environment = restaurant.environment.toLowerCase();
    return category.contains('fine') ||
        category.contains('romantic') ||
        environment.contains('romantic') ||
        environment.contains('cozy') ||
        environment.contains('intimate') ||
        environment.contains('fine');
  }

  bool _isOpenNow(Restaurant restaurant) {
    final openMinutes = _toMinutes(restaurant.openingTime);
    final closeMinutes = _toMinutes(restaurant.closingTime);
    if (openMinutes == null || closeMinutes == null) return false;
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;
    if (closeMinutes < openMinutes) {
      return currentMinutes >= openMinutes || currentMinutes <= closeMinutes;
    }
    return currentMinutes >= openMinutes && currentMinutes <= closeMinutes;
  }

  int? _toMinutes(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return hour * 60 + minute;
  }
}
