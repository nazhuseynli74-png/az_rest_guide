import 'package:geolocator/geolocator.dart';

import '../data/recommendation_cache_store.dart';
import '../data/rest_api_client.dart';
import '../models/restaurant.dart';

class RecommendationService {
  RecommendationService._();

  static final RecommendationService instance = RecommendationService._();

  final RestApiClient _apiClient = RestApiClient();
  final RecommendationCacheStore _cache = RecommendationCacheStore.instance;

  static const int _similarLimit = 5;
  static const int _trendingLimit = 4;

  Future<List<Restaurant>> fetchSimilar({
    required List<Restaurant> allRestaurants,
    required Set<String> favorites,
    required String city,
  }) async {
    final cacheKey = _cacheKey('similar', city);
    final remote = await _tryRemoteRecommendations(
      type: 'similar',
      city: city,
      favoriteIds: favorites.toList(),
    );

    if (remote.isNotEmpty) {
      await _cache.saveIds(cacheKey, remote.map((restaurant) => restaurant.id).toList());
      final mapped = _matchToSource(allRestaurants, remote.map((restaurant) => restaurant.id).toList());
      if (mapped.isNotEmpty) return mapped;
    }

    final cached = await _cache.loadIds(cacheKey);
    if (cached != null) {
      final mapped = _matchToSource(allRestaurants, cached);
      if (mapped.isNotEmpty) return mapped;
    }

    return _buildSimilarLocally(allRestaurants, favorites);
  }

  Future<List<Restaurant>> fetchTrending({
    required List<Restaurant> allRestaurants,
    String? city,
    Position? position,
  }) async {
    final cacheKey = _cacheKey('trending', city);
    final remote = await _tryRemoteRecommendations(
      type: 'trending',
      city: city,
    );

    if (remote.isNotEmpty) {
      await _cache.saveIds(cacheKey, remote.map((restaurant) => restaurant.id).toList());
      final mapped = _matchToSource(allRestaurants, remote.map((restaurant) => restaurant.id).toList());
      if (mapped.isNotEmpty) return mapped;
    }

    final cached = await _cache.loadIds(cacheKey);
    if (cached != null) {
      final mapped = _matchToSource(allRestaurants, cached);
      if (mapped.isNotEmpty) return mapped;
    }

    return _buildTrendingLocally(allRestaurants, position: position);
  }

  String _cacheKey(String prefix, String? city) {
    if (city == null || city.isEmpty) return prefix;
    return '$prefix-$city';
  }

  Future<List<Restaurant>> _tryRemoteRecommendations({
    required String type,
    String? city,
    List<String>? favoriteIds,
  }) async {
    try {
      return await _apiClient.fetchRecommendations(
        type: type,
        city: city,
        favoriteIds: favoriteIds,
      );
    } catch (_) {
      return const [];
    }
  }

  List<Restaurant> _matchToSource(List<Restaurant> source, List<String> ids) {
    final lookup = {for (final entry in source) entry.id: entry};
    return ids.map((id) => lookup[id]).whereType<Restaurant>().toList();
  }

  List<Restaurant> _buildSimilarLocally(
    List<Restaurant> restaurants,
    Set<String> favorites,
  ) {
    final tags = <String>{};
    for (final restaurant in restaurants) {
      if (!favorites.contains(restaurant.id)) continue;
      tags.add(restaurant.category.toLowerCase());
      tags.add(restaurant.environment.toLowerCase());
    }

    final candidates = restaurants.where((restaurant) => !favorites.contains(restaurant.id)).toList();
    candidates.sort((a, b) {
      final scoreA = _similarScore(a, tags);
      final scoreB = _similarScore(b, tags);
      return scoreB.compareTo(scoreA);
    });
    return candidates.take(_similarLimit).toList();
  }

  double _similarScore(Restaurant restaurant, Set<String> favoriteTags) {
    var score = restaurant.averageRating * 3.2;
    score += restaurant.reviews.length * 0.2;
    if (favoriteTags.contains(restaurant.category.toLowerCase())) {
      score += 3;
    }
    if (favoriteTags.contains(restaurant.environment.toLowerCase())) {
      score += 2;
    }
    return score;
  }

  List<Restaurant> _buildTrendingLocally(
    List<Restaurant> restaurants, {
    Position? position,
  }) {
    final list = List<Restaurant>.from(restaurants);
    list.sort((a, b) {
      final scoreA = _trendingScore(a, position);
      final scoreB = _trendingScore(b, position);
      return scoreB.compareTo(scoreA);
    });
    return list.take(_trendingLimit).toList();
  }

  double _trendingScore(Restaurant restaurant, Position? position) {
    double score = restaurant.averageRating * 4;
    score += restaurant.reviews.length * 0.25;
    if (restaurant.availability.values.any((isOpen) => isOpen)) {
      score += 1.5;
    }
    final distance = _distanceFrom(position, restaurant);
    if (distance != null) {
      score += (2000 / (distance + 200)).clamp(0, 3);
    }
    return score;
  }

  double? _distanceFrom(Position? position, Restaurant restaurant) {
    if (position == null || restaurant.latitude == null || restaurant.longitude == null) {
      return null;
    }
    return Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      restaurant.latitude!,
      restaurant.longitude!,
    );
  }
}
