import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/analytics_store.dart';
import '../data/favorites_store.dart';
import '../models/analytics_event.dart';
import '../domain/app_contracts.dart';

class ProfileMetrics {
  final int favoriteCount;
  final int reservationCount;
  final int reviewCount;
  final double averageRating;
  final DateTime? lastReviewAt;
  final DateTime? lastReservationAt;
  final List<AnalyticsEvent> recentReviews;
  final List<AnalyticsEvent> recentReservations;
  final List<AnalyticsEvent> recentFavorites;

  const ProfileMetrics({
    required this.favoriteCount,
    required this.reservationCount,
    required this.reviewCount,
    required this.averageRating,
    this.lastReviewAt,
    this.lastReservationAt,
    required this.recentReviews,
    required this.recentReservations,
    required this.recentFavorites,
  });
}

class ProfileAnalytics implements ProfileGateway {
  ProfileAnalytics._();

  static final ProfileAnalytics instance = ProfileAnalytics._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FavoritesStore _favorites = FavoritesStore.instance;
  final AnalyticsStore _analytics = AnalyticsStore.instance;

  @override
  Future<ProfileMetrics> loadMetrics() async {
    final favorites = await _favorites.load();
    final events = await _analytics.load();
    final user = _auth.currentUser;
    int reservationCount = 0;
    int reviewCount = 0;
    double totalRating = 0;
    DateTime? lastReviewAt;
    DateTime? lastReservationAt;
    final recentReviews = <AnalyticsEvent>[];
    final recentReservations = <AnalyticsEvent>[];
    final recentFavorites = <AnalyticsEvent>[];

    for (final event in events) {
      if (event.type == 'reservation') {
        reservationCount += 1;
        if (lastReservationAt == null || event.createdAt.isAfter(lastReservationAt)) {
          lastReservationAt = event.createdAt;
        }
        recentReservations.add(event);
      }
      if (event.type == 'review') {
        reviewCount += 1;
        final rating = parseRatingDetail(event.detail);
        if (rating != null) {
          totalRating += rating;
        }
        if (lastReviewAt == null || event.createdAt.isAfter(lastReviewAt)) {
          lastReviewAt = event.createdAt;
        }
        recentReviews.add(event);
      }
      if (event.type == 'favorite') {
        recentFavorites.add(event);
      }
    }

    var favoriteCount = favorites.length;
    var averageRating = reviewCount == 0 ? 0.0 : totalRating / reviewCount;

    if (user != null) {
      try {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        final data = userDoc.data();
        if (data != null) {
          favoriteCount = (data['favoritesCount'] as num?)?.toInt() ?? favoriteCount;
          reservationCount =
              (data['reservationCount'] as num?)?.toInt() ?? reservationCount;
          reviewCount = (data['reviewCount'] as num?)?.toInt() ?? reviewCount;
          averageRating =
              (data['averageRating'] as num?)?.toDouble() ?? averageRating;
          if (data['lastReviewAt'] is Timestamp) {
            lastReviewAt = (data['lastReviewAt'] as Timestamp).toDate();
          }
          if (data['lastReservationAt'] is Timestamp) {
            lastReservationAt = (data['lastReservationAt'] as Timestamp).toDate();
          }
        }

        final activitySnapshot = await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('activity')
            .orderBy('createdAt', descending: true)
            .limit(12)
            .get();
        if (activitySnapshot.docs.isNotEmpty) {
          recentReviews.clear();
          recentReservations.clear();
          recentFavorites.clear();
          for (final doc in activitySnapshot.docs) {
            final data = doc.data();
            final createdAt = data['createdAt'] is Timestamp
                ? (data['createdAt'] as Timestamp).toDate()
                : DateTime.now();
            final event = AnalyticsEvent(
              type: data['type'] as String? ?? 'activity',
              detail: data['detail'] as String? ?? '',
              createdAt: createdAt,
            );
            if (event.type == 'review' && recentReviews.length < 4) {
              recentReviews.add(event);
            } else if (event.type == 'reservation' &&
                recentReservations.length < 3) {
              recentReservations.add(event);
            } else if (event.type == 'favorite' && recentFavorites.length < 3) {
              recentFavorites.add(event);
            }
          }
        }
      } catch (_) {
        // Keep local analytics fallback when Firestore is unavailable.
      }
    }

    return ProfileMetrics(
      favoriteCount: favoriteCount,
      reservationCount: reservationCount,
      reviewCount: reviewCount,
      averageRating: averageRating,
      lastReviewAt: lastReviewAt,
      lastReservationAt: lastReservationAt,
      recentReviews: recentReviews.take(4).toList(),
      recentReservations: recentReservations.take(3).toList(),
      recentFavorites: recentFavorites.take(3).toList(),
    );
  }

  static double? parseRatingDetail(String detail) {
    final match = RegExp(r'rating:(\d+)').firstMatch(detail);
    if (match == null) return null;
    return double.tryParse(match.group(1)!);
  }

  static String? parseRestaurantName(String detail) {
    final raw = _extractDetail(detail, 'name');
    if (raw == null) return null;
    return Uri.decodeComponent(raw);
  }

  static String? parseFavoriteAction(String detail) {
    final action = _extractDetail(detail, 'action');
    if (action == null) return null;
    return action;
  }

  static DateTime? parseReservationScheduled(String detail) {
    final raw = _extractDetail(detail, 'scheduled');
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  static String formatDateTime(DateTime dateTime) {
    return '${dateTime.day.toString().padLeft(2, '0')}.${dateTime.month.toString().padLeft(2, '0')}.${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  static String? _extractDetail(String detail, String key) {
    final match = RegExp('$key:([^\\s]+)').firstMatch(detail);
    if (match == null) return null;
    return match.group(1);
  }
}
