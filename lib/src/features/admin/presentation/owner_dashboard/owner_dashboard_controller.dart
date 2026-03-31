import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_providers.dart';
import '../../../../data/profile_analytics.dart';
import '../../../../data/restaurant_submission_store.dart';
import '../../../../models/campaign.dart';
import '../../../../models/menu_item.dart';
import '../../../../models/reservation_record.dart';
import '../../../../models/review.dart';
import '../../../../models/restaurant.dart';
import '../../../../utils/app_exception.dart';
import 'owner_dashboard_constants.dart';

final ownerDashboardControllerProvider = AutoDisposeAsyncNotifierProvider<
    OwnerDashboardController, OwnerDashboardState>(OwnerDashboardController.new);

class OwnerReservationFeedState {
  const OwnerReservationFeedState({
    this.items = const [],
    this.isLoadingMore = false,
    this.visibleCount = 8,
    this.hasMore = false,
    this.nextCursor,
  });

  final List<ReservationRecord> items;
  final bool isLoadingMore;
  final int visibleCount;
  final bool hasMore;
  final DateTime? nextCursor;

  OwnerReservationFeedState copyWith({
    List<ReservationRecord>? items,
    bool? isLoadingMore,
    int? visibleCount,
    bool? hasMore,
    DateTime? Function()? nextCursor,
  }) {
    return OwnerReservationFeedState(
      items: items ?? this.items,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      visibleCount: visibleCount ?? this.visibleCount,
      hasMore: hasMore ?? this.hasMore,
      nextCursor: nextCursor != null ? nextCursor() : this.nextCursor,
    );
  }
}

class OwnerDashboardState {
  const OwnerDashboardState({
    this.restaurants = const [],
    this.recentSubmissions = const [],
    this.reservationFeed = const OwnerReservationFeedState(),
    this.selectedRestaurantReviews = const [],
    required this.metrics,
    this.fcmToken,
    this.selectedRestaurant,
    this.draftMenu = const [],
    this.draftImages = const [],
    this.draftAvailability = const {},
    this.isCampaignHappyHour = false,
    this.isLoadingSelectedReviews = false,
    this.isRefreshing = false,
  });

  final List<Restaurant> restaurants;
  final List<RestaurantSubmission> recentSubmissions;
  final OwnerReservationFeedState reservationFeed;
  final List<Review> selectedRestaurantReviews;
  final ProfileMetrics metrics;
  final String? fcmToken;
  final Restaurant? selectedRestaurant;
  final List<MenuItem> draftMenu;
  final List<String> draftImages;
  final Map<String, bool> draftAvailability;
  final bool isCampaignHappyHour;
  final bool isLoadingSelectedReviews;
  final bool isRefreshing;

  List<ReservationRecord> get recentReservations => reservationFeed.items;
  bool get isLoadingMoreReservations => reservationFeed.isLoadingMore;
  int get reservationDisplayCount => reservationFeed.visibleCount;
  bool get hasMoreReservations => reservationFeed.hasMore;
  DateTime? get nextReservationCursor => reservationFeed.nextCursor;

  OwnerDashboardState copyWith({
    List<Restaurant>? restaurants,
    List<RestaurantSubmission>? recentSubmissions,
    OwnerReservationFeedState? reservationFeed,
    List<Review>? selectedRestaurantReviews,
    ProfileMetrics? metrics,
    String? Function()? fcmToken,
    Restaurant? Function()? selectedRestaurant,
    List<MenuItem>? draftMenu,
    List<String>? draftImages,
    Map<String, bool>? draftAvailability,
    bool? isCampaignHappyHour,
    bool? isLoadingSelectedReviews,
    bool? isRefreshing,
  }) {
    return OwnerDashboardState(
      restaurants: restaurants ?? this.restaurants,
      recentSubmissions: recentSubmissions ?? this.recentSubmissions,
      reservationFeed: reservationFeed ?? this.reservationFeed,
      selectedRestaurantReviews:
          selectedRestaurantReviews ?? this.selectedRestaurantReviews,
      metrics: metrics ?? this.metrics,
      fcmToken: fcmToken != null ? fcmToken() : this.fcmToken,
      selectedRestaurant: selectedRestaurant != null
          ? selectedRestaurant()
          : this.selectedRestaurant,
      draftMenu: draftMenu ?? this.draftMenu,
      draftImages: draftImages ?? this.draftImages,
      draftAvailability: draftAvailability ?? this.draftAvailability,
      isCampaignHappyHour: isCampaignHappyHour ?? this.isCampaignHappyHour,
      isLoadingSelectedReviews:
          isLoadingSelectedReviews ?? this.isLoadingSelectedReviews,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }
}

class OwnerDashboardController extends AutoDisposeAsyncNotifier<OwnerDashboardState> {
  static const int _initialReservationDisplayCount = 8;
  static const Map<String, bool> _defaultAvailability = {
    '12:00': true,
    '14:00': true,
    '16:00': false,
    '18:00': true,
    '20:00': true,
    '22:00': false,
  };

  @override
  Future<OwnerDashboardState> build() async {
    ref.listen<AsyncValue<OwnerDashboardData>>(ownerDashboardLiveDataProvider, (
      previous,
      next,
    ) async {
      final current = state.valueOrNull;
      if (current == null || !next.hasValue) return;
      final updated = await _buildStateFromData(
        next.requireValue,
        previous: current,
      );
      state = AsyncValue.data(updated);
    });
    return _fetchDashboard();
  }

  Future<void> loadMoreReservations() async {
    final current = state.valueOrNull;
    if (current == null ||
        !current.hasMoreReservations ||
        current.isLoadingMoreReservations) {
      return;
    }
    _setState(
      (value) => value.copyWith(
        reservationFeed: value.reservationFeed.copyWith(isLoadingMore: true),
      ),
    );
    try {
      final restaurantIds = current.restaurants.map((restaurant) => restaurant.id).toSet();
      final collected = <ReservationRecord>[];
      DateTime? cursor = current.nextReservationCursor;
      var keepLoading = true;
      while (collected.length < _initialReservationDisplayCount && keepLoading) {
        final page = await ref.read(restaurantRepositoryProvider).fetchReservations(
              limit: _initialReservationDisplayCount + 1,
              startAfterCreatedAt: cursor,
            );
        if (page.isEmpty) {
          keepLoading = false;
          break;
        }
        cursor = page.last.createdAt;
        collected.addAll(
          page.where((reservation) => restaurantIds.contains(reservation.restaurantId)),
        );
        keepLoading = page.length > _initialReservationDisplayCount;
      }
      final pageItems = collected.take(_initialReservationDisplayCount).toList();
      final hasMore = keepLoading || collected.length > _initialReservationDisplayCount;
      final merged = [...current.recentReservations, ...pageItems];
      _setState(
        (value) => value.copyWith(
          reservationFeed: value.reservationFeed.copyWith(
            items: merged,
            visibleCount: merged.length,
            hasMore: hasMore,
            isLoadingMore: false,
            nextCursor: () => hasMore ? cursor : null,
          ),
        ),
      );
    } catch (_) {
      _setState(
        (value) => value.copyWith(
          reservationFeed: value.reservationFeed.copyWith(isLoadingMore: false),
        ),
      );
    }
  }

  Future<void> refresh() async {
    final previous = state.valueOrNull;
    if (previous != null) {
      state = AsyncValue.data(previous.copyWith(isRefreshing: true));
    } else {
      state = const AsyncValue.loading();
    }

    state = await AsyncValue.guard(
      () => _fetchDashboard(previous: previous),
    );
  }

  Future<void> selectRestaurant(Restaurant? restaurant) async {
    final current = state.valueOrNull;
    if (current == null) return;

    state = AsyncValue.data(
      current.copyWith(
        selectedRestaurant: () => restaurant,
        selectedRestaurantReviews: const [],
        draftMenu: const [],
        draftImages: const [],
        draftAvailability: _availabilityFor(restaurant),
        isCampaignHappyHour: false,
        isLoadingSelectedReviews: restaurant != null,
        reservationFeed: current.reservationFeed.copyWith(
          isLoadingMore: false,
          visibleCount: current.recentReservations.length,
          hasMore: current.hasMoreReservations,
          nextCursor: () => current.nextReservationCursor,
        ),
      ),
    );

    await _refreshSelectedRestaurantReviews();
  }

  void setCampaignHappyHour(bool value) {
    _setState((current) => current.copyWith(isCampaignHappyHour: value));
  }

  void addDraftMenuItem(MenuItem item) {
    _setState((current) => current.copyWith(draftMenu: [...current.draftMenu, item]));
  }

  void removeDraftMenuItem(MenuItem item) {
    _setState(
      (current) => current.copyWith(
        draftMenu: current.draftMenu.where((entry) => entry != item).toList(),
      ),
    );
  }

  void clearDraftMenu() {
    _setState((current) => current.copyWith(draftMenu: const []));
  }

  void addDraftImage(String url) {
    final current = state.valueOrNull;
    if (current == null || current.draftImages.contains(url)) return;
    _setState(
      (value) => value.copyWith(draftImages: [...value.draftImages, url]),
    );
  }

  void removeDraftImage(String url) {
    _setState(
      (current) => current.copyWith(
        draftImages:
            current.draftImages.where((entry) => entry != url).toList(),
      ),
    );
  }

  void updateAvailabilitySlot(String time, bool enabled) {
    final current = state.valueOrNull;
    if (current == null) return;
    final next = Map<String, bool>.from(current.draftAvailability);
    next[time] = enabled;
    _setState((value) => value.copyWith(draftAvailability: next));
  }

  Future<String?> submitOwnerRestaurant(RestaurantSubmission submission) async {
    final message = await ref
        .read(ownerDashboardActionsProvider.notifier)
        .submitOwnerRestaurant(submission);
    await refresh();

    final current = state.valueOrNull;
    if (current == null) return message;
    Restaurant? match;
    for (final restaurant in current.restaurants) {
      final sameName = restaurant.name.trim().toLowerCase() ==
          submission.restaurant.trim().toLowerCase();
      final sameCity = restaurant.city.trim().toLowerCase() ==
          submission.city.trim().toLowerCase();
      if (sameName && sameCity) {
        match = restaurant;
        break;
      }
    }
    if (match != null) {
      await selectRestaurant(match);
    }
    return message;
  }

  Future<void> createCampaign({
    required String title,
    required String description,
    double? discountPercent,
  }) async {
    final current = _requireState();
    final restaurant = current.selectedRestaurant;
    if (restaurant == null) {
      throw const AppException('Evvelce restoran secin.');
    }

    await _runTrackedAction(OwnerDashboardActionKeys.campaignCreate, () async {
      final campaignRef = FirebaseFirestore.instance
          .collection('restaurants')
          .doc(restaurant.id)
          .collection('campaigns')
          .doc('campaign_${DateTime.now().millisecondsSinceEpoch}');
      await campaignRef.set({
        'id': campaignRef.id,
        'title': title,
        'description': description,
        'discountPercent': discountPercent,
        'isHappyHour': current.isCampaignHappyHour,
        'position': restaurant.campaigns.length,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(restaurant.id)
          .set({'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
      await refresh();
      setCampaignHappyHour(false);
    });
  }

  Future<void> deleteCampaign(Campaign campaign) async {
    final restaurant = _requireState().selectedRestaurant;
    if (restaurant == null) {
      throw const AppException('Evvelce restoran secin.');
    }

    await _runTrackedAction(OwnerDashboardActionKeys.campaignDelete, () async {
      final collection = FirebaseFirestore.instance
          .collection('restaurants')
          .doc(restaurant.id)
          .collection('campaigns');
      if (campaign.id.isNotEmpty) {
        await collection.doc(campaign.id).delete();
      } else {
        final snapshot = await collection
            .where('title', isEqualTo: campaign.title)
            .where('description', isEqualTo: campaign.description)
            .limit(1)
            .get();
        if (snapshot.docs.isNotEmpty) {
          await snapshot.docs.first.reference.delete();
        }
      }
      await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(restaurant.id)
          .set({'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
      await refresh();
    });
  }

  Future<String?> updateMenu() async {
    final current = _requireState();
    final restaurant = current.selectedRestaurant;
    if (restaurant == null) {
      throw const AppException('Evvelce restoran secin.');
    }
    if (current.draftMenu.isEmpty) {
      throw const AppException('Gondermek ucun en azi bir yemek elave edin.');
    }

    final message = await ref.read(ownerDashboardActionsProvider.notifier).updateMenu(
          restaurantId: restaurant.id,
          menu: [...restaurant.menu, ...current.draftMenu],
        );
    final refreshed = await _fetchDashboard(
      previous: current.copyWith(draftMenu: const []),
    );
    state = AsyncValue.data(refreshed);
    return message;
  }

  Future<String?> updateImages() async {
    final current = _requireState();
    final restaurant = current.selectedRestaurant;
    if (restaurant == null) {
      throw const AppException('Evvelce restoran secin.');
    }
    if (current.draftImages.isEmpty) {
      throw const AppException('Gondermek ucun en azi bir sekil URL elave edin.');
    }

    final message = await ref.read(ownerDashboardActionsProvider.notifier).updateImages(
          restaurantId: restaurant.id,
          images: [...restaurant.images, ...current.draftImages],
        );
    final refreshed = await _fetchDashboard(
      previous: current.copyWith(draftImages: const []),
    );
    state = AsyncValue.data(refreshed);
    return message;
  }

  Future<String?> updatePriceRange(String priceRange) async {
    final restaurant = _requireState().selectedRestaurant;
    if (restaurant == null) {
      throw const AppException('Evvelce restoran secin.');
    }
    final message = await ref
        .read(ownerDashboardActionsProvider.notifier)
        .updatePriceRange(restaurantId: restaurant.id, priceRange: priceRange);
    await refresh();
    return message;
  }

  Future<String?> updateAvailability() async {
    final current = _requireState();
    final restaurant = current.selectedRestaurant;
    if (restaurant == null) {
      throw const AppException('Evvelce restoran secin.');
    }
    final message = await ref
        .read(ownerDashboardActionsProvider.notifier)
        .updateAvailability(
          restaurantId: restaurant.id,
          availability: current.draftAvailability,
        );
    await refresh();
    return message;
  }

  Future<void> updateReservationStatus(
    ReservationRecord reservation,
    String status,
  ) async {
    await _runTrackedAction(OwnerDashboardActionKeys.reservationStatus, () async {
      final authUser = ref.read(authServiceProvider).currentUser;
      final role = await ref.read(currentUserRoleProvider.future);
      if (role == AppUserRole.owner) {
        final ownedRestaurants = await ref.read(ownedRestaurantsProvider.future);
        final canManageReservation = ownedRestaurants.any(
          (restaurant) =>
              restaurant.id == reservation.restaurantId &&
              restaurant.ownerId == authUser?.uid,
        );
        if (!canManageReservation) {
          throw const AppException('Bu rezervasiya size aid deyil.');
        }
      }
      await ref
          .read(restaurantRepositoryProvider)
          .updateReservationStatus(reservation.id, status);
      await ref
          .read(notificationServiceProvider)
          .showReservationStatusNotification(
            restaurantName: reservation.restaurantName,
            status: status,
          );
      await refresh();
    });
  }

  Future<void> updateReviewReply(Review review, String ownerReply) async {
    final restaurant = _requireState().selectedRestaurant;
    if (restaurant == null) {
      throw const AppException('Evvelce restoran secin.');
    }
    await ref.read(ownerDashboardActionsProvider.notifier).updateReviewReply(
          restaurantId: restaurant.id,
          reviewCreatedAt: review.createdAt,
          reviewer: review.reviewer,
          comment: review.comment,
          ownerReply: ownerReply,
        );
    await _refreshSelectedRestaurantReviews();
  }

  OwnerDashboardState _requireState() {
    final current = state.valueOrNull;
    if (current == null) {
      throw const AppException('Dashboard melumatlari hele hazir deyil.');
    }
    return current;
  }

  void _setState(OwnerDashboardState Function(OwnerDashboardState current) update) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncValue.data(update(current));
  }

  Future<T> _runTrackedAction<T>(
    String action,
    Future<T> Function() operation,
  ) async {
    ref.read(ownerActionStatusProvider.notifier).start(action);
    try {
      return await operation();
    } finally {
      ref.read(ownerActionStatusProvider.notifier).stop(action);
    }
  }

  Future<void> _refreshSelectedRestaurantReviews() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final restaurant = current.selectedRestaurant;
    if (restaurant == null) {
      state = AsyncValue.data(
        current.copyWith(
          selectedRestaurantReviews: const [],
          isLoadingSelectedReviews: false,
        ),
      );
      return;
    }

    state = AsyncValue.data(current.copyWith(isLoadingSelectedReviews: true));
    final reviews = await _loadRestaurantReviews(restaurant);
    final latest = state.valueOrNull;
    if (latest == null) return;
    state = AsyncValue.data(
      latest.copyWith(
        selectedRestaurantReviews: reviews,
        isLoadingSelectedReviews: false,
      ),
    );
  }

  Future<OwnerDashboardState> _fetchDashboard({
    OwnerDashboardState? previous,
  }) async {
    ref.invalidate(ownerDashboardDataProvider);
    final data =
        await ref.read(ownerDashboardDataProvider.future).timeout(const Duration(seconds: 6));
    return _buildStateFromData(data, previous: previous);
  }

  Future<OwnerDashboardState> _buildStateFromData(
    OwnerDashboardData data, {
    OwnerDashboardState? previous,
  }) async {
    final selectedRestaurant = _resolveSelectedRestaurant(
      restaurants: data.restaurants,
      previousId: previous?.selectedRestaurant?.id,
    );
    final sameRestaurant = previous?.selectedRestaurant?.id == selectedRestaurant?.id;
    final reviews = await _loadRestaurantReviews(selectedRestaurant);

    return OwnerDashboardState(
      restaurants: data.restaurants,
      recentSubmissions: data.recentSubmissions,
      reservationFeed: OwnerReservationFeedState(
        items: data.recentReservations,
        isLoadingMore: false,
        visibleCount: data.recentReservations.length,
        hasMore: data.hasMoreReservations,
        nextCursor: data.nextReservationCursor,
      ),
      selectedRestaurantReviews: reviews,
      metrics: data.metrics,
      fcmToken: data.fcmToken,
      selectedRestaurant: selectedRestaurant,
      draftMenu: sameRestaurant ? previous?.draftMenu ?? const [] : const [],
      draftImages: sameRestaurant ? previous?.draftImages ?? const [] : const [],
      draftAvailability: sameRestaurant
          ? previous?.draftAvailability ?? _availabilityFor(selectedRestaurant)
          : _availabilityFor(selectedRestaurant),
      isCampaignHappyHour:
          sameRestaurant ? previous?.isCampaignHappyHour ?? false : false,
      isLoadingSelectedReviews: false,
      isRefreshing: false,
    );
  }

  Future<List<Review>> _loadRestaurantReviews(Restaurant? restaurant) async {
    if (restaurant == null) return const [];
    try {
      return await ref.read(getRestaurantReviewsUseCaseProvider).call(
            restaurantId: restaurant.id,
            limit: 50,
          );
    } catch (_) {
      return restaurant.reviews;
    }
  }

  Restaurant? _resolveSelectedRestaurant({
    required List<Restaurant> restaurants,
    required String? previousId,
  }) {
    if (restaurants.isEmpty) return null;
    if (previousId != null) {
      for (final restaurant in restaurants) {
        if (restaurant.id == previousId) {
          return restaurant;
        }
      }
    }
    return restaurants.first;
  }

  Map<String, bool> _availabilityFor(Restaurant? restaurant) {
    final source = restaurant?.availability;
    if (source == null || source.isEmpty) {
      return Map<String, bool>.from(_defaultAvailability);
    }
    return Map<String, bool>.from(source);
  }
}
