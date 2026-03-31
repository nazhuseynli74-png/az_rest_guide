import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/app_contracts.dart';
import '../models/menu_item.dart';
import '../models/review.dart';
import '../models/restaurant.dart';
import '../models/reservation_record.dart';
import '../models/reservation_request.dart';
import 'reservation_store.dart';
import 'restaurant_repository.dart';
import 'restaurant_submission_store.dart';

const bool kUseFirestorePrimary = bool.fromEnvironment(
  'AZ_REST_USE_FIRESTORE',
  defaultValue: true,
);

class FirestoreRestaurantRepository implements RestaurantGateway {
  FirestoreRestaurantRepository._();

  static final FirestoreRestaurantRepository instance =
      FirestoreRestaurantRepository._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final RestaurantGateway _fallback = RestaurantRepository.instance;
  final ReservationStore _reservationStore = ReservationStore.instance;

  List<String> _buildSearchKeywords(Map<String, dynamic> data) {
    final tokens = <String>{};

    void addValue(dynamic value) {
      final text = (value ?? '').toString().toLowerCase();
      final normalized = text.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
      for (final token in normalized.split(RegExp(r'\s+'))) {
        final trimmed = token.trim();
        if (trimmed.length >= 2) {
          tokens.add(trimmed);
        }
      }
    }

    addValue(data['name']);
    addValue(data['city']);
    addValue(data['district']);
    addValue(data['category']);
    addValue(data['environment']);
    addValue(data['description']);
    addValue(data['address']);
    addValue(data['priceRange']);
    for (final item in (data['menu'] as List<dynamic>? ?? const [])) {
      if (item is Map<String, dynamic>) {
        addValue(item['name']);
        addValue(item['description']);
      }
    }

    return tokens.toList()..sort();
  }

  @override
  Future<List<Restaurant>> fetchAll() async {
    if (!kUseFirestorePrimary) {
      return _fallback.fetchAll();
    }
    try {
      final snapshot = await _firestore.collection('restaurants').get();
      if (snapshot.docs.isEmpty) {
        return _fallback.fetchAll();
      }
      final restaurants = await Future.wait(snapshot.docs.map(_mapRestaurant));
      return restaurants.where((restaurant) => restaurant.isActive).toList();
    } catch (_) {
      return _fallback.fetchAll();
    }
  }

  @override
  Future<List<Restaurant>> restaurantsByCity(String city) async {
    if (!kUseFirestorePrimary) {
      return _fallback.restaurantsByCity(city);
    }
    try {
      final snapshot = await _firestore
          .collection('restaurants')
          .where('city', isEqualTo: city)
          .get();
      if (snapshot.docs.isEmpty) {
        return _fallback.restaurantsByCity(city);
      }
      final restaurants = await Future.wait(snapshot.docs.map(_mapRestaurant));
      return restaurants.where((restaurant) => restaurant.isActive).toList();
    } catch (_) {
      return _fallback.restaurantsByCity(city);
    }
  }

  @override
  Future<List<RestaurantSubmission>> fetchAdminSubmissions() async {
    try {
      final localSubmissions = await _fallback.fetchAdminSubmissions();
      final snapshot = await _firestore
          .collection('restaurantSubmissions')
          .orderBy('createdAt', descending: true)
          .limit(200)
          .get();
      final remoteSubmissions = snapshot.docs
          .map(
            (doc) => RestaurantSubmission.fromJson({
              ..._normalizeFirestoreMap(doc.data()),
              'id': doc.id,
            }),
          )
          .toList();
      if (remoteSubmissions.isEmpty) {
        return localSubmissions;
      }

      final merged = <String, RestaurantSubmission>{};
      for (final submission in remoteSubmissions) {
        merged[_submissionKey(submission)] = submission;
      }
      for (final submission in localSubmissions) {
        merged.putIfAbsent(_submissionKey(submission), () => submission);
      }
      final result = merged.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return result;
    } catch (_) {
      return _fallback.fetchAdminSubmissions();
    }
  }

  Future<Restaurant> _mapRestaurant(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final data = _normalizeFirestoreMap(doc.data() ?? <String, dynamic>{});
    final location = data['location'];
    if (location is Map<String, dynamic>) {
      data.putIfAbsent('latitude', () => (location['latitude'] as num?)?.toDouble());
      data.putIfAbsent(
        'longitude',
        () => (location['longitude'] as num?)?.toDouble(),
      );
    }
    final menuSnapshot = await doc.reference.collection('menuItems').get();
    final photoSnapshot = await doc.reference.collection('photos').get();
    final campaignSnapshot = await doc.reference.collection('campaigns').get();
    if (menuSnapshot.docs.isNotEmpty) {
      final items = menuSnapshot.docs
        ..sort(
          (a, b) => ((a.data()['position'] as num?)?.toInt() ?? 0).compareTo(
            (b.data()['position'] as num?)?.toInt() ?? 0,
          ),
        );
      data['menu'] = items
          .map((entry) => _normalizeFirestoreMap(entry.data()))
          .toList();
    } else {
      data.putIfAbsent('menu', () => const []);
    }
    if (photoSnapshot.docs.isNotEmpty) {
      final items = photoSnapshot.docs
        ..sort(
          (a, b) => ((a.data()['position'] as num?)?.toInt() ?? 0).compareTo(
            (b.data()['position'] as num?)?.toInt() ?? 0,
          ),
        );
      data['images'] = items
          .map(
            (entry) =>
                (entry.data()['url'] as String?) ??
                (entry.data()['imageUrl'] as String?) ??
                '',
          )
          .where((entry) => entry.isNotEmpty)
          .toList();
    } else {
      data.putIfAbsent('images', () => const []);
    }
    if (campaignSnapshot.docs.isNotEmpty) {
      final items = campaignSnapshot.docs
        ..sort(
          (a, b) => ((a.data()['position'] as num?)?.toInt() ?? 0).compareTo(
            (b.data()['position'] as num?)?.toInt() ?? 0,
          ),
        );
      data['campaigns'] = items
          .map(
            (entry) => {
              ..._normalizeFirestoreMap(entry.data()),
              'id': entry.id,
            },
          )
          .toList();
    } else {
      data.putIfAbsent('campaigns', () => const []);
    }
    data.putIfAbsent('reviews', () => const []);
    data.putIfAbsent('id', () => doc.id);
    return Restaurant.fromJson(data);
  }

  Future<void> _recordUserActivity({
    required String type,
    required String detail,
    required Map<String, dynamic> summaryUpdates,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final userRef = _firestore.collection('users').doc(user.uid);
    await userRef.set({
      ...summaryUpdates,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await userRef.collection('activity').add({
      'type': type,
      'detail': detail,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Map<String, dynamic> _normalizeFirestoreMap(Map<String, dynamic> raw) {
    final normalized = <String, dynamic>{};
    for (final entry in raw.entries) {
      normalized[entry.key] = _normalizeValue(entry.value);
    }
    return normalized;
  }

  dynamic _normalizeValue(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toIso8601String();
    }
    if (value is GeoPoint) {
      return <String, double>{'latitude': value.latitude, 'longitude': value.longitude};
    }
    if (value is Map<String, dynamic>) {
      final normalized = <String, dynamic>{};
      for (final entry in value.entries) {
        normalized[entry.key] = _normalizeValue(entry.value);
      }
      if (normalized.length == 2 &&
          normalized.containsKey('latitude') &&
          normalized.containsKey('longitude')) {
        return normalized;
      }
      return normalized;
    }
    if (value is List) {
      return value.map(_normalizeValue).toList();
    }
    return value;
  }

  @override
  Future<String?> addSubmission(RestaurantSubmission submission) async {
    if (!kUseFirestorePrimary) {
      return _fallback.addSubmission(submission);
    }
    try {
      final docRef = submission.id.isNotEmpty
          ? _firestore.collection('restaurantSubmissions').doc(submission.id)
          : _firestore.collection('restaurantSubmissions').doc();
      final normalized = submission.id.isNotEmpty
          ? submission
          : submission.copyWith(id: docRef.id);
      await docRef.set({
        ...normalized.toJson(),
        'userId': _auth.currentUser?.uid ?? '',
        'createdAt': Timestamp.fromDate(normalized.createdAt),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _recordUserActivity(
        type: 'restaurant_submission',
        detail: 'restaurant:${normalized.restaurant} city:${normalized.city}',
        summaryUpdates: const <String, dynamic>{},
      );
      return await _fallback.addSubmission(normalized);
    } catch (_) {
      return _fallback.addSubmission(submission);
    }
  }

  @override
  Future<void> approveSubmission({
    required RestaurantSubmission submission,
    required String reviewedBy,
  }) async {
    if (!kUseFirestorePrimary) {
      return _fallback.approveSubmission(
        submission: submission,
        reviewedBy: reviewedBy,
      );
    }
    try {
      final approved = submission.copyWith(
        status: 'approved',
        reviewedAt: DateTime.now(),
        reviewedBy: reviewedBy,
      );
      final submissionRef = _firestore
          .collection('restaurantSubmissions')
          .doc(approved.id);
      final restaurant = approved.toRestaurant();
      final restaurantRef = _firestore.collection('restaurants').doc(restaurant.id);
      await _firestore.runTransaction((transaction) async {
        transaction.set(submissionRef, {
          ...approved.toJson(),
          'reviewedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        transaction.set(restaurantRef, {
          ...restaurant.toJson(),
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
      await _recordUserActivity(
        type: 'submission_approved',
        detail: 'restaurant:${restaurant.id}',
        summaryUpdates: const <String, dynamic>{},
      );
      await _fallback.approveSubmission(
        submission: approved,
        reviewedBy: reviewedBy,
      );
    } catch (_) {
      return _fallback.approveSubmission(
        submission: submission,
        reviewedBy: reviewedBy,
      );
    }
  }

  @override
  Future<void> rejectSubmission({
    required RestaurantSubmission submission,
    required String reviewedBy,
    String note = '',
  }) async {
    if (!kUseFirestorePrimary) {
      return _fallback.rejectSubmission(
        submission: submission,
        reviewedBy: reviewedBy,
        note: note,
      );
    }
    try {
      await _firestore.collection('restaurantSubmissions').doc(submission.id).set({
        ...submission
            .copyWith(
              status: 'rejected',
              reviewedAt: DateTime.now(),
              reviewedBy: reviewedBy,
              reviewNote: note,
            )
            .toJson(),
        'reviewedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _recordUserActivity(
        type: 'submission_rejected',
        detail: 'submission:${submission.id}',
        summaryUpdates: const <String, dynamic>{},
      );
      await _fallback.rejectSubmission(
        submission: submission,
        reviewedBy: reviewedBy,
        note: note,
      );
    } catch (_) {
      return _fallback.rejectSubmission(
        submission: submission,
        reviewedBy: reviewedBy,
        note: note,
      );
    }
  }

  @override
  Future<void> setRestaurantActive({
    required String restaurantId,
    required bool isActive,
  }) async {
    if (!kUseFirestorePrimary) {
      return _fallback.setRestaurantActive(
        restaurantId: restaurantId,
        isActive: isActive,
      );
    }
    try {
      await _firestore.collection('restaurants').doc(restaurantId).set({
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _recordUserActivity(
        type: isActive ? 'restaurant_reactivated' : 'restaurant_archived',
        detail: 'restaurant:$restaurantId',
        summaryUpdates: const <String, dynamic>{},
      );
      await _fallback.setRestaurantActive(
        restaurantId: restaurantId,
        isActive: isActive,
      );
    } catch (_) {
      return _fallback.setRestaurantActive(
        restaurantId: restaurantId,
        isActive: isActive,
      );
    }
  }

  String _submissionKey(RestaurantSubmission submission) {
    return '${submission.restaurant.toLowerCase()}|${submission.city.toLowerCase()}|${submission.createdAt.toIso8601String()}';
  }

  @override
  Future<String?> updateMenu(String restaurantId, List<MenuItem> menu) async {
    if (!kUseFirestorePrimary) {
      return _fallback.updateMenu(restaurantId, menu);
    }
    try {
      final menuRef = _firestore
          .collection('restaurants')
          .doc(restaurantId)
          .collection('menuItems');
      final existing = await menuRef.get();
      final batch = _firestore.batch();
      for (final doc in existing.docs) {
        batch.delete(doc.reference);
      }
      for (var index = 0; index < menu.length; index++) {
        batch.set(menuRef.doc('item_$index'), {
          ...menu[index].toJson(),
          'position': index,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      batch.update(_firestore.collection('restaurants').doc(restaurantId), {
        'menuItemCount': menu.length,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      await syncRestaurantSearchMetadata(restaurantId);
      return 'Menu updated';
    } catch (_) {
      return _fallback.updateMenu(restaurantId, menu);
    }
  }

  @override
  Future<String?> updateImages(String restaurantId, List<String> images) async {
    if (!kUseFirestorePrimary) {
      return _fallback.updateImages(restaurantId, images);
    }
    try {
      final photosRef = _firestore
          .collection('restaurants')
          .doc(restaurantId)
          .collection('photos');
      final existing = await photosRef.get();
      final batch = _firestore.batch();
      for (final doc in existing.docs) {
        batch.delete(doc.reference);
      }
      for (var index = 0; index < images.length; index++) {
        batch.set(photosRef.doc('photo_$index'), {
          'url': images[index],
          'position': index,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      batch.update(_firestore.collection('restaurants').doc(restaurantId), {
        'photoCount': images.length,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      return 'Images updated';
    } catch (_) {
      return _fallback.updateImages(restaurantId, images);
    }
  }

  @override
  Future<String?> updatePriceRange(String restaurantId, String priceRange) async {
    if (!kUseFirestorePrimary) {
      return _fallback.updatePriceRange(restaurantId, priceRange);
    }
    try {
      await _firestore.collection('restaurants').doc(restaurantId).update({
        'priceRange': priceRange,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await syncRestaurantSearchMetadata(restaurantId);
      return 'Price range updated';
    } catch (_) {
      return _fallback.updatePriceRange(restaurantId, priceRange);
    }
  }

  @override
  Future<String?> updateQrMenuUrl(String restaurantId, String qrMenuUrl) async {
    if (!kUseFirestorePrimary) {
      return _fallback.updateQrMenuUrl(restaurantId, qrMenuUrl);
    }
    try {
      await _firestore.collection('restaurants').doc(restaurantId).update({
        'qrMenuUrl': qrMenuUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await syncRestaurantSearchMetadata(restaurantId);
      return 'PDF link updated';
    } catch (_) {
      return _fallback.updateQrMenuUrl(restaurantId, qrMenuUrl);
    }
  }

  @override
  Future<String?> updateAvailability(
    String restaurantId,
    Map<String, bool> availability,
  ) async {
    if (!kUseFirestorePrimary) {
      return _fallback.updateAvailability(restaurantId, availability);
    }
    try {
      await _firestore.collection('restaurants').doc(restaurantId).update({
        'availability': availability,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return 'Availability updated';
    } catch (_) {
      return _fallback.updateAvailability(restaurantId, availability);
    }
  }

  @override
  Future<String?> submitReservation(ReservationRequest request) async {
    if (!kUseFirestorePrimary) {
      return _fallback.submitReservation(request);
    }
    try {
      final restaurantRef = _firestore
          .collection('restaurants')
          .doc(request.restaurantId);
      final reservationRef = restaurantRef.collection('reservations').doc();
      final record = ReservationRecord(
        id: reservationRef.id,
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
      );
      await reservationRef.set({
        ...record.toJson(),
        'userId': _auth.currentUser?.uid ?? '',
        'scheduledAt': Timestamp.fromDate(record.scheduledAt),
        'createdAt': FieldValue.serverTimestamp(),
      });
      await restaurantRef.update({
        'lastReservationAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _reservationStore.add(record);
      await _recordUserActivity(
        type: 'reservation',
        detail:
            'restaurant:${request.restaurantId} scheduled:${request.scheduledAt.toIso8601String()}',
        summaryUpdates: {
          'reservationCount': FieldValue.increment(1),
          'lastReservationAt': FieldValue.serverTimestamp(),
        },
      );
      return 'Reservation submitted';
    } catch (_) {
      return _fallback.submitReservation(request);
    }
  }

  @override
  Future<List<ReservationRecord>> fetchReservations({
    int limit = 200,
    DateTime? startAfterCreatedAt,
  }) async {
    if (!kUseFirestorePrimary) {
      return _fallback.fetchReservations(
        limit: limit,
        startAfterCreatedAt: startAfterCreatedAt,
      );
    }
    try {
      var query = _firestore
          .collectionGroup('reservations')
          .orderBy('createdAt', descending: true);
      if (startAfterCreatedAt != null) {
        query = query.startAfter([Timestamp.fromDate(startAfterCreatedAt)]);
      }
      final snapshot = await query.limit(limit).get();
      final remote = snapshot.docs.map((doc) {
        final data = _normalizeFirestoreMap(doc.data());
        data['id'] = (data['id'] as String?) ?? doc.id;
        return ReservationRecord.fromJson(data);
      }).toList();
      final local = await _reservationStore.load();
      final localFiltered = startAfterCreatedAt == null
          ? local
          : local.where((record) => record.createdAt.isBefore(startAfterCreatedAt)).toList();
      final merged = <String, ReservationRecord>{};
      for (final record in remote) {
        merged[record.id] = record;
      }
      for (final record in localFiltered) {
        merged.putIfAbsent(record.id, () => record);
      }
      final items = merged.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items.take(limit).toList();
    } catch (_) {
      return _fallback.fetchReservations(
        limit: limit,
        startAfterCreatedAt: startAfterCreatedAt,
      );
    }
  }

  @override
  Future<void> updateReservationStatus(String reservationId, String status) async {
    if (!kUseFirestorePrimary) {
      return _fallback.updateReservationStatus(reservationId, status);
    }
    try {
      final snapshot = await _firestore
          .collectionGroup('reservations')
          .where('id', isEqualTo: reservationId)
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty) {
        await snapshot.docs.first.reference.update({
          'status': status,
          'checkedInAt': status == 'checked_in'
              ? FieldValue.serverTimestamp()
              : null,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await _reservationStore.updateStatus(reservationId, status);
    } catch (_) {
      return _fallback.updateReservationStatus(reservationId, status);
    }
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
    if (!kUseFirestorePrimary) {
      return _fallback.submitReview(
        restaurantId: restaurantId,
        reviewer: reviewer,
        comment: comment,
        rating: rating,
        imageUrls: imageUrls,
        verifiedVisit: verifiedVisit,
        verificationLabel: verificationLabel,
        reservationId: reservationId,
      );
    }
    try {
      final docRef = _firestore.collection('restaurants').doc(restaurantId);
      final reviewRef = docRef.collection('reviews').doc();
      await _firestore.runTransaction((transaction) async {
        final restaurantSnapshot = await transaction.get(docRef);
        if (!restaurantSnapshot.exists) {
          throw StateError('Restaurant not found');
        }
        final data = restaurantSnapshot.data() ?? <String, dynamic>{};
        final currentCount = (data['reviewCount'] as num?)?.toInt() ?? 0;
        final currentRating = (data['rating'] as num?)?.toDouble() ?? 0;
        final nextCount = currentCount + 1;
        final nextRating = ((currentRating * currentCount) + rating) / nextCount;

        final reviewPayload = Review(
          id: reviewRef.id,
          reviewer: reviewer,
          comment: comment,
          rating: rating,
          createdAt: DateTime.now(),
          imageUrls: imageUrls,
          verifiedVisit: verifiedVisit,
          verificationLabel: verificationLabel,
          reservationId: reservationId,
        ).toJson();

        transaction.set(reviewRef, {
          ...reviewPayload,
          'userId': _auth.currentUser?.uid ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.update(docRef, {
          'rating': nextRating,
          'averageRating': nextRating,
          'reviewCount': nextCount,
          'ratingSum': FieldValue.increment(rating),
          'ratingCounts.$rating': FieldValue.increment(1),
          'lastReviewAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
      final user = _auth.currentUser;
      if (user != null) {
        final userRef = _firestore.collection('users').doc(user.uid);
        await _firestore.runTransaction((transaction) async {
          final snapshot = await transaction.get(userRef);
          final data = snapshot.data() ?? <String, dynamic>{};
          final currentReviewCount = (data['reviewCount'] as num?)?.toInt() ?? 0;
          final currentRatingSum = (data['ratingSum'] as num?)?.toDouble() ?? 0;
          final nextReviewCount = currentReviewCount + 1;
          final nextRatingSum = currentRatingSum + rating;
          transaction.set(userRef, {
            'reviewCount': nextReviewCount,
            'ratingSum': nextRatingSum,
            'averageRating': nextRatingSum / nextReviewCount,
            'lastReviewAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        });
        await userRef.collection('activity').add({
          'type': 'review',
          'detail': 'rating:$rating restaurant:$restaurantId',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      return 'Review submitted';
    } catch (_) {
      return _fallback.submitReview(
        restaurantId: restaurantId,
        reviewer: reviewer,
        comment: comment,
        rating: rating,
        imageUrls: imageUrls,
        verifiedVisit: verifiedVisit,
        verificationLabel: verificationLabel,
        reservationId: reservationId,
      );
    }
  }

  @override
  Future<List<Review>> fetchRestaurantReviews({
    required String restaurantId,
    int limit = 20,
    DateTime? startAfter,
  }) async {
    if (!kUseFirestorePrimary) {
      return _fallback.fetchRestaurantReviews(
        restaurantId: restaurantId,
        limit: limit,
        startAfter: startAfter,
      );
    }
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('restaurants')
          .doc(restaurantId)
          .collection('reviews')
          .orderBy('createdAt', descending: true)
          .limit(limit);
      if (startAfter != null) {
        query = query.startAfter([Timestamp.fromDate(startAfter)]);
      }
      final snapshot = await query.get();
      return snapshot.docs.map((doc) {
        final data = _normalizeFirestoreMap(doc.data());
        data['id'] = doc.id;
        return Review.fromJson(data);
      }).toList();
    } catch (_) {
      return _fallback.fetchRestaurantReviews(
        restaurantId: restaurantId,
        limit: limit,
        startAfter: startAfter,
      );
    }
  }

  @override
  Future<void> updateReviewReply({
    required String restaurantId,
    required DateTime reviewCreatedAt,
    required String reviewer,
    required String comment,
    required String ownerReply,
  }) async {
    if (!kUseFirestorePrimary) {
      return _fallback.updateReviewReply(
        restaurantId: restaurantId,
        reviewCreatedAt: reviewCreatedAt,
        reviewer: reviewer,
        comment: comment,
        ownerReply: ownerReply,
      );
    }
    try {
      final reviewsRef = _firestore
          .collection('restaurants')
          .doc(restaurantId)
          .collection('reviews');
      final snapshot = await reviewsRef
          .where('reviewer', isEqualTo: reviewer)
          .where('comment', isEqualTo: comment)
          .get();
      QueryDocumentSnapshot<Map<String, dynamic>>? target;
      for (final doc in snapshot.docs) {
        final ts = doc.data()['createdAt'];
        if (ts is! Timestamp) continue;
        if (ts.toDate().isAtSameMomentAs(reviewCreatedAt)) {
          target = doc;
          break;
        }
      }
      if (target == null) {
        throw StateError('Review not found');
      }
      await target.reference.update({
        'ownerReply': ownerReply,
        'ownerReplyAt': ownerReply.trim().isEmpty
            ? null
            : FieldValue.serverTimestamp(),
      });
      await _firestore.collection('restaurants').doc(restaurantId).update({
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      return _fallback.updateReviewReply(
        restaurantId: restaurantId,
        reviewCreatedAt: reviewCreatedAt,
        reviewer: reviewer,
        comment: comment,
        ownerReply: ownerReply,
      );
    }
  }

  @override
  Future<void> updateSponsorship({
    required String restaurantId,
    required bool isSponsored,
    required String tier,
    String label = '',
  }) {
    return _fallback.updateSponsorship(
      restaurantId: restaurantId,
      isSponsored: isSponsored,
      tier: tier,
      label: label,
    );
  }

  Future<void> syncRestaurantSearchMetadata(String restaurantId) async {
    final docRef = _firestore.collection('restaurants').doc(restaurantId);
    final snapshot = await docRef.get();
    if (!snapshot.exists) return;
    final data = _normalizeFirestoreMap(snapshot.data() ?? <String, dynamic>{});
    final openingTime = (data['openingTime'] as String?) ?? '';
    final closingTime = (data['closingTime'] as String?) ?? '';
    await docRef.set({
      'searchKeywords': _buildSearchKeywords(data),
      'openingHoursSummary':
          openingTime.isNotEmpty && closingTime.isNotEmpty
              ? '$openingTime-$closingTime'
              : '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<int> pendingSyncCount() {
    return _fallback.pendingSyncCount();
  }
}
