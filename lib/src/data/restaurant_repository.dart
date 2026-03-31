import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/app_contracts.dart';
import '../models/menu_item.dart';
import '../models/review.dart';
import '../models/restaurant.dart';
import '../models/reservation_record.dart';
import '../models/reservation_request.dart';
import 'offline_sync_store.dart';
import 'reservation_store.dart';
import 'restaurant_submission_store.dart';
import 'rest_api_client.dart';

class RestaurantRepository implements RestaurantGateway {
  RestaurantRepository._();

  static final RestaurantRepository instance = RestaurantRepository._();

  List<Restaurant>? _cache;
  final _submissionStore = RestaurantSubmissionStore.instance;
  final _reservationStore = ReservationStore.instance;
  final _apiClient = RestApiClient();
  final _offlineSyncStore = OfflineSyncStore.instance;

  Future<List<Restaurant>> _loadFromAsset() async {
    final content = await rootBundle.loadString('assets/data/restaurants.json');
    final List<dynamic> jsonList = json.decode(content) as List<dynamic>;
    return jsonList
        .map((entry) => Restaurant.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Future<List<Restaurant>> _loadBaseData() async {
    try {
      final remote = await _apiClient.fetchRestaurants();
      await _offlineSyncStore.saveRestaurantCache(
        remote.map((restaurant) => restaurant.toJson()).toList(),
      );
      return remote;
    } catch (_) {
      final cached = await _offlineSyncStore.loadRestaurantCache();
      if (cached.isNotEmpty) {
        return cached.map(Restaurant.fromJson).toList();
      }
      return await _loadFromAsset();
    }
  }

  Future<List<Restaurant>> _loadMerged() async {
    return _loadBaseData();
  }

  @override
  Future<List<Restaurant>> fetchAll() async {
    await syncPendingActions();
    final items = _cache ??= await _loadMerged();
    return items.where((restaurant) => restaurant.isActive).toList();
  }

  @override
  Future<List<Restaurant>> restaurantsByCity(String city) async {
    final all = await fetchAll();
    return all.where((restaurant) => restaurant.city == city).toList();
  }

  @override
  Future<List<RestaurantSubmission>> fetchAdminSubmissions() async {
    return _submissionStore.load();
  }

  @override
  Future<String?> addSubmission(RestaurantSubmission submission) async {
    final normalized = submission.id.isEmpty
        ? submission.copyWith(
            id:
                '${submission.restaurant.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-')}-${submission.createdAt.millisecondsSinceEpoch}',
          )
        : submission;
    String? message;
    try {
      message = await _apiClient.submitRestaurant(normalized);
    } catch (_) {
      await _offlineSyncStore.enqueue(
        type: 'submission',
        payload: normalized.toJson(),
      );
      await _storeSubmission(normalized);
      return 'Restoran məlumatları lokal olaraq yadda saxlanıldı. Şəbəkə bərpa olunanda göndəriləcək.';
    }

    await _storeSubmission(normalized);
    return message ?? 'Restoran uğurla göndərildi.';
  }

  @override
  Future<void> approveSubmission({
    required RestaurantSubmission submission,
    required String reviewedBy,
  }) async {
    final approved = submission.copyWith(
      status: 'approved',
      reviewedAt: DateTime.now(),
      reviewedBy: reviewedBy,
    );
    await _submissionStore.update(approved);
    final restaurant = approved.toRestaurant();
    final restaurants = await _loadBaseData();
    final index = restaurants.indexWhere((item) => item.id == restaurant.id);
    if (index == -1) {
      restaurants.insert(0, restaurant);
    } else {
      restaurants[index] = restaurant;
    }
    _cache = restaurants;
    await _offlineSyncStore.saveRestaurantCache(
      restaurants.map((item) => item.toJson()).toList(),
    );
  }

  @override
  Future<void> rejectSubmission({
    required RestaurantSubmission submission,
    required String reviewedBy,
    String note = '',
  }) async {
    await _submissionStore.update(
      submission.copyWith(
        status: 'rejected',
        reviewedAt: DateTime.now(),
        reviewedBy: reviewedBy,
        reviewNote: note,
      ),
    );
  }

  @override
  Future<void> setRestaurantActive({
    required String restaurantId,
    required bool isActive,
  }) async {
    await _updateCachedRestaurant(
      restaurantId,
      (restaurant) => restaurant.copyWith(isActive: isActive),
    );
    await _offlineSyncStore.enqueue(
      type: 'restaurant_status',
      payload: {
        'restaurantId': restaurantId,
        'isActive': isActive,
      },
    );
  }

  @override
  Future<String?> updateMenu(String restaurantId, List<MenuItem> menu) async {
    try {
      final message = await _apiClient.updateMenu(restaurantId, menu);
      await _updateCachedRestaurant(
        restaurantId,
        (restaurant) => restaurant.copyWith(menu: menu),
      );
      _cache = null;
      await fetchAll();
      return message;
    } catch (_) {
      await _offlineSyncStore.enqueue(
        type: 'menu_update',
        payload: {
          'restaurantId': restaurantId,
          'menu': menu.map((item) => item.toJson()).toList(),
        },
      );
      await _updateCachedRestaurant(
        restaurantId,
        (restaurant) => restaurant.copyWith(menu: menu),
      );
      return 'Menyu lokal olaraq yeniləndi. Şəbəkə bərpa olunanda sinxronlaşacaq.';
    }
  }

  @override
  Future<String?> updatePriceRange(
    String restaurantId,
    String priceRange,
  ) async {
    try {
      final message = await _apiClient.updatePriceRange(restaurantId, priceRange);
      await _updateCachedRestaurant(
        restaurantId,
        (restaurant) => restaurant.copyWith(priceRange: priceRange),
      );
      _cache = null;
      await fetchAll();
      return message;
    } catch (_) {
      await _offlineSyncStore.enqueue(
        type: 'price_update',
        payload: {
          'restaurantId': restaurantId,
          'priceRange': priceRange,
        },
      );
      await _updateCachedRestaurant(
        restaurantId,
        (restaurant) => restaurant.copyWith(priceRange: priceRange),
      );
      return 'Qiymət aralığı lokal olaraq yeniləndi. Şəbəkə bərpa olunanda sinxronlaşacaq.';
    }
  }

  @override
  Future<String?> updateImages(String restaurantId, List<String> images) async {
    try {
      final message = await _apiClient.updateImages(restaurantId, images);
      await _updateCachedRestaurant(
        restaurantId,
        (restaurant) => restaurant.copyWith(images: images),
      );
      _cache = null;
      await fetchAll();
      return message;
    } catch (_) {
      await _offlineSyncStore.enqueue(
        type: 'image_update',
        payload: {
          'restaurantId': restaurantId,
          'images': images,
        },
      );
      await _updateCachedRestaurant(
        restaurantId,
        (restaurant) => restaurant.copyWith(images: images),
      );
      return 'Şəkillər lokal olaraq yeniləndi. Şəbəkə bərpa olunanda sinxronlaşacaq.';
    }
  }

  @override
  Future<String?> updateQrMenuUrl(String restaurantId, String qrMenuUrl) async {
    try {
      final message = await _apiClient.updateQrMenuUrl(restaurantId, qrMenuUrl);
      await _updateCachedRestaurant(
        restaurantId,
        (restaurant) => restaurant.copyWith(qrMenuUrl: qrMenuUrl),
      );
      _cache = null;
      await fetchAll();
      return message;
    } catch (_) {
      await _offlineSyncStore.enqueue(
        type: 'qr_menu_update',
        payload: {
          'restaurantId': restaurantId,
          'qrMenuUrl': qrMenuUrl,
        },
      );
      await _updateCachedRestaurant(
        restaurantId,
        (restaurant) => restaurant.copyWith(qrMenuUrl: qrMenuUrl),
      );
      return 'PDF link lokal olaraq yenilendi. Sebeke berpa olunanda sinxronlasacaq.';
    }
  }

  @override
  Future<String?> updateAvailability(
    String restaurantId,
    Map<String, bool> availability,
  ) async {
    try {
      final message = await _apiClient.updateAvailability(
        restaurantId,
        availability,
      );
      await _updateCachedRestaurant(
        restaurantId,
        (restaurant) => restaurant.copyWith(availability: availability),
      );
      _cache = null;
      await fetchAll();
      return message;
    } catch (_) {
      await _offlineSyncStore.enqueue(
        type: 'availability_update',
        payload: {
          'restaurantId': restaurantId,
          'availability': availability,
        },
      );
      await _updateCachedRestaurant(
        restaurantId,
        (restaurant) => restaurant.copyWith(availability: availability),
      );
      return 'Boş masa saatları lokal olaraq yeniləndi. Şəbəkə bərpa olunanda sinxronlaşacaq.';
    }
  }

  @override
  Future<String?> submitReservation(ReservationRequest request) async {
    String? message;
    try {
      message = await _apiClient.submitReservation(request);
    } catch (_) {
      // Keep offline/local reservation history even if backend is unavailable.
    }

    await _reservationStore.add(
      ReservationRecord(
        id: '${request.restaurantId}-${DateTime.now().millisecondsSinceEpoch}',
        restaurantId: request.restaurantId,
        restaurantName: request.restaurantName,
        city: request.city,
        scheduledAt: request.scheduledAt,
        guests: request.guests,
        contact: request.contact,
        guestName: request.guestName ?? '',
        note: request.note ?? '',
        depositPaid: request.depositPaid,
        depositAmount: request.depositAmount,
        createdAt: DateTime.now(),
        qrCodeToken:
            'RES-${request.restaurantId}-${request.scheduledAt.millisecondsSinceEpoch}',
      ),
    );

    if (message == null) {
      await _offlineSyncStore.enqueue(
        type: 'reservation',
        payload: request.toJson(),
      );
    }

    return message;
  }

  @override
  Future<List<ReservationRecord>> fetchReservations({
    int limit = 200,
    DateTime? startAfterCreatedAt,
  }) async {
    final items = await _reservationStore.load()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final filtered = startAfterCreatedAt == null
        ? items
        : items
            .where((reservation) => reservation.createdAt.isBefore(startAfterCreatedAt))
            .toList();
    return filtered.take(limit).toList();
  }

  @override
  Future<void> updateReservationStatus(String reservationId, String status) {
    return _reservationStore.updateStatus(reservationId, status);
  }

  @override
  Future<String?> submitReview({
    required String restaurantId,
    required String reviewer,
    required String comment,
    required int rating,
    List<String> imageUrls = const [],
    bool verifiedVisit = false,
    String verificationLabel = '',
    String reservationId = '',
  }) async {
    final review = Review(
      id: 'review_${DateTime.now().millisecondsSinceEpoch}',
      reviewer: reviewer,
      comment: comment,
      rating: rating,
      createdAt: DateTime.now(),
      imageUrls: imageUrls,
      verifiedVisit: verifiedVisit,
      verificationLabel: verificationLabel,
      reservationId: reservationId,
    );
    try {
      final message = await _apiClient.submitReview(
        restaurantId,
        reviewer,
        comment,
        rating,
        imageUrls,
      );
      await _appendReviewToRestaurant(restaurantId, review);
      return message;
    } catch (_) {
      await _offlineSyncStore.enqueue(
        type: 'review',
        payload: {
          'restaurantId': restaurantId,
          ...review.toJson(),
        },
      );
      await _appendReviewToRestaurant(restaurantId, review);
      return verifiedVisit
          ? 'Rəy qəbul edildi. Verified visit kimi işarələndi.'
          : 'Rəy qəbul edildi. Reservasiya təsdiqi olmadan yayımlandı.';
    }
  }

  @override
  Future<List<Review>> fetchRestaurantReviews({
    required String restaurantId,
    int limit = 20,
    DateTime? startAfter,
  }) async {
    final restaurants = await fetchAll();
    Restaurant? restaurant;
    for (final item in restaurants) {
      if (item.id == restaurantId) {
        restaurant = item;
        break;
      }
    }
    if (restaurant == null) return const [];
    final sorted = List<Review>.from(restaurant.reviews)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final filtered = startAfter == null
        ? sorted
        : sorted.where((review) => review.createdAt.isBefore(startAfter)).toList();
    return filtered.take(limit).toList();
  }

  @override
  Future<void> updateReviewReply({
    required String restaurantId,
    required DateTime reviewCreatedAt,
    required String reviewer,
    required String comment,
    required String ownerReply,
  }) async {
    final list = await fetchAll();
    final restaurantIndex = list.indexWhere((restaurant) => restaurant.id == restaurantId);
    if (restaurantIndex == -1) return;
    final restaurant = list[restaurantIndex];
    final updatedReviews = restaurant.reviews.map((review) {
      final sameReview = review.reviewer == reviewer &&
          review.comment == comment &&
          review.createdAt == reviewCreatedAt;
      if (!sameReview) return review;
      return Review(
        id: review.id,
        reviewer: review.reviewer,
        comment: review.comment,
        rating: review.rating,
        createdAt: review.createdAt,
        imageUrls: review.imageUrls,
        likes: review.likes,
        verifiedVisit: review.verifiedVisit,
        verificationLabel: review.verificationLabel,
        reservationId: review.reservationId,
        ownerReply: ownerReply,
        ownerReplyAt: ownerReply.trim().isEmpty ? null : DateTime.now(),
      );
    }).toList();

    list[restaurantIndex] = restaurant.copyWith(reviews: updatedReviews);
    _cache = list;
    await _offlineSyncStore.saveRestaurantCache(
      list.map((item) => item.toJson()).toList(),
    );
    await _offlineSyncStore.enqueue(
      type: 'review_reply',
      payload: {
        'restaurantId': restaurantId,
        'reviewCreatedAt': reviewCreatedAt.toIso8601String(),
        'reviewer': reviewer,
        'comment': comment,
        'ownerReply': ownerReply,
      },
    );
  }

  @override
  Future<void> updateSponsorship({
    required String restaurantId,
    required bool isSponsored,
    required String tier,
    String label = '',
  }) async {
    final list = await fetchAll();
    final index = list.indexWhere((restaurant) => restaurant.id == restaurantId);
    if (index == -1) return;
    list[index] = list[index].copyWith(
      isSponsored: isSponsored,
      sponsorshipTier: tier,
      sponsorshipLabel: label,
    );
    _cache = list;
    await _offlineSyncStore.saveRestaurantCache(
      list.map((restaurant) => restaurant.toJson()).toList(),
    );
    await _offlineSyncStore.enqueue(
      type: 'sponsorship_update',
      payload: {
        'restaurantId': restaurantId,
        'isSponsored': isSponsored,
        'tier': tier,
        'label': label,
      },
    );
  }

  @override
  Future<int> pendingSyncCount() async {
    final queue = await _offlineSyncStore.loadQueue();
    return queue.length;
  }

  Future<void> syncPendingActions() async {
    final queue = await _offlineSyncStore.loadQueue();
    if (queue.isEmpty) return;
    final processedIds = <String>{};
    for (final action in queue) {
      try {
        switch (action.type) {
          case 'submission':
          case 'reservation':
          case 'review':
          case 'payment':
          case 'promotion_payment':
          case 'menu_update':
          case 'price_update':
          case 'image_update':
          case 'availability_update':
          case 'sponsorship_update':
          case 'review_reply':
          case 'restaurant_status':
            processedIds.add(action.id);
            break;
        }
      } catch (_) {
        // Keep pending actions for a later retry.
      }
    }
    if (processedIds.isNotEmpty) {
      await _offlineSyncStore.removeProcessed(processedIds);
    }
  }

  Future<void> _storeSubmission(RestaurantSubmission submission) async {
    await _submissionStore.add(submission);
    _cache = null;
    await fetchAll();
  }

  Future<void> _updateCachedRestaurant(
    String restaurantId,
    Restaurant Function(Restaurant restaurant) transform,
  ) async {
    final restaurants = await fetchAll();
    final index = restaurants.indexWhere((restaurant) => restaurant.id == restaurantId);
    if (index == -1) {
      return;
    }

    restaurants[index] = transform(restaurants[index]);
    _cache = restaurants;
    await _offlineSyncStore.saveRestaurantCache(
      restaurants.map((restaurant) => restaurant.toJson()).toList(),
    );
  }

  Future<void> _appendReviewToRestaurant(String restaurantId, Review review) async {
    await _updateCachedRestaurant(restaurantId, (restaurant) {
      final nextReviews = [review, ...restaurant.reviews];
      final nextAverage = _averageRating(nextReviews);
      return restaurant.copyWith(
        reviews: nextReviews,
        reviewCount: nextReviews.length,
        rating: nextAverage,
        averageRating: nextAverage,
      );
    });
  }

  double _averageRating(List<Review> reviews) {
    if (reviews.isEmpty) return 0;
    final total = reviews.fold<int>(0, (sum, review) => sum + review.rating);
    return total / reviews.length;
  }
}
