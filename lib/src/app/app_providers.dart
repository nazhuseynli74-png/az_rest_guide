import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/accessibility_store.dart';
import '../data/ai_recommendation_service.dart';
import '../data/analytics_store.dart';
import '../data/api_monitor_store.dart';
import '../data/favorites_store.dart';
import '../data/firestore_restaurant_repository.dart';
import '../data/growth_store.dart';
import '../data/locale_store.dart';
import '../data/loyalty_store.dart';
import '../data/payment_service.dart';
import '../data/profile_analytics.dart';
import '../data/restaurant_submission_store.dart';
import '../data/saved_lists_store.dart';
import '../data/support_ticket_store.dart';
import '../data/theme_store.dart';
import '../domain/app_contracts.dart';
import '../domain/app_use_cases.dart';
import '../features/auth/data/auth_service.dart';
import '../features/admin/presentation/owner_dashboard/owner_dashboard_constants.dart';
import '../models/reservation_record.dart';
import '../models/payment_record.dart';
import '../models/menu_item.dart';
import '../models/analytics_event.dart';
import '../models/restaurant.dart';
import '../models/support_ticket.dart';
import '../notifications/notification_service.dart';
import '../utils/app_exception.dart';

class LocaleController extends StateNotifier<Locale> {
  LocaleController() : super(const Locale('az')) {
    _load();
  }

  Future<void> _load() async {
    final stored = await LocaleStore.instance.load();
    if (stored != null) {
      state = stored;
    }
  }

  Future<void> setLocale(Locale locale) async {
    if (state == locale) return;
    state = locale;
    await LocaleStore.instance.save(locale);
  }
}

class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController() : super(ThemeMode.light) {
    _load();
  }

  Future<void> _load() async {
    final stored = await ThemeStore.instance.load();
    if (stored != null) {
      state = stored;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    await ThemeStore.instance.save(mode);
  }
}

class AccessibilityController extends StateNotifier<AccessibilitySettings> {
  AccessibilityController() : super(const AccessibilitySettings()) {
    _load();
  }

  Future<void> _load() async {
    state = await AccessibilityStore.instance.load();
  }

  Future<void> setSettings(AccessibilitySettings settings) async {
    if (state.textScale == settings.textScale &&
        state.highContrast == settings.highContrast) {
      return;
    }
    state = settings;
    await AccessibilityStore.instance.save(settings);
  }
}

class ActionStatusController extends StateNotifier<Set<String>> {
  ActionStatusController() : super(<String>{});

  bool isRunning(String key) => state.contains(key);

  void start(String key) {
    state = {...state, key};
  }

  void stop(String key) {
    final next = {...state};
    next.remove(key);
    state = next;
  }
}

@immutable
class RestaurantDiscoveryState {
  const RestaurantDiscoveryState({
    this.activeFilters = const <String>{},
    this.selectedCategory = 'all',
    this.selectedPriceBand = 'all',
    this.minimumRating = 0,
    this.distanceLimitKm,
    this.nearbyOnly = false,
  });

  final Set<String> activeFilters;
  final String selectedCategory;
  final String selectedPriceBand;
  final double minimumRating;
  final double? distanceLimitKm;
  final bool nearbyOnly;

  RestaurantDiscoveryState copyWith({
    Set<String>? activeFilters,
    String? selectedCategory,
    String? selectedPriceBand,
    double? minimumRating,
    Object? distanceLimitKm = _unset,
    bool? nearbyOnly,
  }) {
    return RestaurantDiscoveryState(
      activeFilters: activeFilters ?? this.activeFilters,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedPriceBand: selectedPriceBand ?? this.selectedPriceBand,
      minimumRating: minimumRating ?? this.minimumRating,
      distanceLimitKm: identical(distanceLimitKm, _unset)
          ? this.distanceLimitKm
          : distanceLimitKm as double?,
      nearbyOnly: nearbyOnly ?? this.nearbyOnly,
    );
  }

  int get advancedFilterCount {
    var count = 0;
    if (selectedCategory != 'all') count++;
    if (selectedPriceBand != 'all') count++;
    if (minimumRating > 0) count++;
    if (distanceLimitKm != null) count++;
    return count;
  }
}

class RestaurantDiscoveryController
    extends StateNotifier<RestaurantDiscoveryState> {
  RestaurantDiscoveryController() : super(const RestaurantDiscoveryState());

  void toggleFilter(String key) {
    final next = {...state.activeFilters};
    if (next.contains(key)) {
      next.remove(key);
    } else {
      next.add(key);
    }
    state = state.copyWith(activeFilters: next);
  }

  void setCategory(String category) {
    state = state.copyWith(selectedCategory: category);
  }

  void setPriceBand(String band) {
    state = state.copyWith(selectedPriceBand: band);
  }

  void setMinimumRating(double rating) {
    state = state.copyWith(minimumRating: rating);
  }

  void setDistanceLimitKm(double? value) {
    state = state.copyWith(distanceLimitKm: value);
  }

  void setNearbyOnly(bool value) {
    state = state.copyWith(nearbyOnly: value);
  }

  void clearAdvancedFilters() {
    state = state.copyWith(
      selectedCategory: 'all',
      selectedPriceBand: 'all',
      minimumRating: 0,
      distanceLimitKm: null,
    );
  }

  void resetAll() {
    state = const RestaurantDiscoveryState();
  }
}

@immutable
class BookingDraftState {
  const BookingDraftState({
    this.selectedDate,
    this.selectedTime,
    this.guestCount = 2,
    this.payDepositNow = true,
    this.depositPaid = false,
    this.paymentStatusLabel,
    this.selectedTable = '18',
  });

  final DateTime? selectedDate;
  final TimeOfDay? selectedTime;
  final int guestCount;
  final bool payDepositNow;
  final bool depositPaid;
  final String? paymentStatusLabel;
  final String selectedTable;

  BookingDraftState copyWith({
    Object? selectedDate = _unset,
    Object? selectedTime = _unset,
    int? guestCount,
    bool? payDepositNow,
    bool? depositPaid,
    Object? paymentStatusLabel = _unset,
    String? selectedTable,
  }) {
    return BookingDraftState(
      selectedDate: identical(selectedDate, _unset)
          ? this.selectedDate
          : selectedDate as DateTime?,
      selectedTime: identical(selectedTime, _unset)
          ? this.selectedTime
          : selectedTime as TimeOfDay?,
      guestCount: guestCount ?? this.guestCount,
      payDepositNow: payDepositNow ?? this.payDepositNow,
      depositPaid: depositPaid ?? this.depositPaid,
      paymentStatusLabel: identical(paymentStatusLabel, _unset)
          ? this.paymentStatusLabel
          : paymentStatusLabel as String?,
      selectedTable: selectedTable ?? this.selectedTable,
    );
  }
}

class BookingDraftController extends StateNotifier<BookingDraftState> {
  BookingDraftController() : super(const BookingDraftState());

  void setDate(DateTime? date) {
    state = state.copyWith(selectedDate: date);
  }

  void setTime(TimeOfDay? time) {
    state = state.copyWith(selectedTime: time);
  }

  void changeGuests(int delta) {
    state = state.copyWith(
      guestCount: (state.guestCount + delta).clamp(1, 10),
    );
  }

  void setGuestCount(int guests) {
    state = state.copyWith(guestCount: guests.clamp(1, 10));
  }

  void setPayDepositNow(bool value) {
    state = state.copyWith(
      payDepositNow: value,
      depositPaid: value ? state.depositPaid : false,
      paymentStatusLabel: value ? state.paymentStatusLabel : 'No deposit',
    );
  }

  void markDepositPaid(String label) {
    state = state.copyWith(
      depositPaid: true,
      paymentStatusLabel: label,
      payDepositNow: true,
    );
  }

  void selectTable(String tableId) {
    state = state.copyWith(selectedTable: tableId);
  }

  void resetDeposit() {
    state = state.copyWith(
      depositPaid: false,
      paymentStatusLabel: null,
    );
  }

  void reset() {
    state = const BookingDraftState();
  }
}

const Object _unset = Object();

enum AppUserRole { guest, user, owner, admin }

final localeControllerProvider =
    StateNotifierProvider<LocaleController, Locale>((ref) {
      return LocaleController();
    });

final themeModeControllerProvider =
    StateNotifierProvider<ThemeModeController, ThemeMode>((ref) {
      return ThemeModeController();
    });

final accessibilityControllerProvider =
    StateNotifierProvider<AccessibilityController, AccessibilitySettings>((ref) {
      return AccessibilityController();
    });

final authServiceProvider = Provider<AuthGateway>((ref) {
  return AuthService.instance;
});

final restaurantRepositoryProvider = Provider<RestaurantGateway>((ref) {
  return FirestoreRestaurantRepository.instance;
});

final paymentServiceProvider = Provider<PaymentGateway>((ref) {
  return PaymentService.instance;
});

final profileGatewayProvider = Provider<ProfileGateway>((ref) {
  return ProfileAnalytics.instance;
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService.instance;
});

final analyticsStoreProvider = Provider<AnalyticsStore>((ref) {
  return AnalyticsStore.instance;
});

final analyticsProvider = FutureProvider<List<AnalyticsEvent>>((ref) async {
  return ref.read(analyticsStoreProvider).load();
});

final loyaltyStoreProvider = Provider<LoyaltyStore>((ref) {
  return LoyaltyStore.instance;
});

final growthStoreProvider = Provider<GrowthStore>((ref) {
  return GrowthStore.instance;
});

final growthProfileProvider = FutureProvider<GrowthProfile>((ref) async {
  return ref.watch(growthStoreProvider).load();
});

final loyaltyStateProvider = FutureProvider<LoyaltyState>((ref) async {
  return ref.watch(loyaltyStoreProvider).load();
});

final savedListsStoreProvider = Provider<SavedListsStore>((ref) {
  return SavedListsStore.instance;
});

final savedRestaurantListsProvider =
    FutureProvider<List<SavedRestaurantList>>((ref) async {
  return ref.watch(savedListsStoreProvider).load();
});

final creatorListsProvider = FutureProvider<List<SavedRestaurantList>>((ref) async {
  final restaurants = await ref.watch(restaurantsProvider.future);
  return buildCreatorLists(restaurants);
});

final recommendationServiceProvider = Provider<AiRecommendationService>((ref) {
  return AiRecommendationService.instance;
});

final getRestaurantsUseCaseProvider = Provider<GetRestaurantsUseCase>((ref) {
  return GetRestaurantsUseCase(ref.watch(restaurantRepositoryProvider));
});

final submitReservationUseCaseProvider =
    Provider<SubmitReservationUseCase>((ref) {
      return SubmitReservationUseCase(ref.watch(restaurantRepositoryProvider));
    });

final submitReviewUseCaseProvider = Provider<SubmitReviewUseCase>((ref) {
  return SubmitReviewUseCase(ref.watch(restaurantRepositoryProvider));
});

final getRestaurantReviewsUseCaseProvider =
    Provider<GetRestaurantReviewsUseCase>((ref) {
      return GetRestaurantReviewsUseCase(
        ref.watch(restaurantRepositoryProvider),
      );
    });

final signInWithEmailUseCaseProvider = Provider<SignInWithEmailUseCase>((ref) {
  return SignInWithEmailUseCase(ref.watch(authServiceProvider));
});

final createAccountUseCaseProvider = Provider<CreateAccountUseCase>((ref) {
  return CreateAccountUseCase(ref.watch(authServiceProvider));
});

final signOutUseCaseProvider = Provider<SignOutUseCase>((ref) {
  return SignOutUseCase(ref.watch(authServiceProvider));
});

final payReservationDepositUseCaseProvider =
    Provider<PayReservationDepositUseCase>((ref) {
      return PayReservationDepositUseCase(ref.watch(paymentServiceProvider));
    });

final authStateChangesProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

final currentUserRoleProvider = FutureProvider<AppUserRole>((ref) async {
  final user = ref.watch(authServiceProvider).currentUser;
  if (user == null) return AppUserRole.guest;
  final normalizedEmail = (user.email ?? '').trim().toLowerCase();
  if (normalizedEmail == 'admin@azrestguide.com') {
    return AppUserRole.admin;
  }
  if (normalizedEmail == 'owner@azrestguide.com') {
    return AppUserRole.owner;
  }
  try {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final role = (snapshot.data()?['role'] as String? ?? 'user').toLowerCase();
    switch (role) {
      case 'admin':
        return AppUserRole.admin;
      case 'owner':
        return AppUserRole.owner;
    }
  } catch (_) {}

  try {
    final restaurants = await ref.watch(restaurantsProvider.future);
    final ownsRestaurant = restaurants.any(
      (restaurant) =>
          restaurant.ownerId.isNotEmpty && restaurant.ownerId == user.uid,
    );
    if (ownsRestaurant) {
      return AppUserRole.owner;
    }
  } catch (_) {}

  try {
    final submissions = await RestaurantSubmissionStore.instance.load();
    if (normalizedEmail.isNotEmpty &&
        submissions.any(
          (submission) => submission.email.trim().toLowerCase() == normalizedEmail,
        )) {
      return AppUserRole.owner;
    }
  } catch (_) {}

  return AppUserRole.user;
});

final ownedRestaurantsProvider = FutureProvider<List<Restaurant>>((ref) async {
  final user = ref.watch(authServiceProvider).currentUser;
  final role = await ref.watch(currentUserRoleProvider.future);
  if (user == null || role == AppUserRole.guest || role == AppUserRole.user) {
    return const <Restaurant>[];
  }
  final restaurants = await ref.watch(restaurantsProvider.future);
  if (role == AppUserRole.admin) {
    return restaurants;
  }
  return restaurants.where((restaurant) => restaurant.ownerId == user.uid).toList();
});

final supportInboxProvider = FutureProvider<List<SupportTicket>>((ref) async {
  final user = ref.watch(authServiceProvider).currentUser;
  final role = await ref.watch(currentUserRoleProvider.future);
  if (user == null || role == AppUserRole.guest || role == AppUserRole.user) {
    return const <SupportTicket>[];
  }
  try {
    final snapshot = await FirebaseFirestore.instance
        .collectionGroup('supportTickets')
        .orderBy('lastUpdatedAt', descending: true)
        .limit(200)
        .get();
    final tickets = snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      final normalized = <String, dynamic>{};
      for (final entry in data.entries) {
        normalized[entry.key] = _normalizeFirestoreValue(entry.value);
      }
      normalized['id'] = normalized['id'] ?? doc.id;
      return SupportTicket.fromJson(normalized);
    }).toList();
    if (role == AppUserRole.admin) {
      return tickets;
    }
    final owned = await ref.watch(ownedRestaurantsProvider.future);
    final ownedIds = owned.map((restaurant) => restaurant.id).toSet();
    return tickets
        .where((ticket) => ownedIds.contains(ticket.restaurantId))
        .toList();
  } catch (_) {
    return const <SupportTicket>[];
  }
});

dynamic _normalizeFirestoreValue(dynamic value) {
  if (value is Timestamp) {
    return value.toDate().toIso8601String();
  }
  if (value is Map<String, dynamic>) {
    final normalized = <String, dynamic>{};
    for (final entry in value.entries) {
      normalized[entry.key] = _normalizeFirestoreValue(entry.value);
    }
    return normalized;
  }
  if (value is List) {
    return value.map(_normalizeFirestoreValue).toList();
  }
  return value;
}

final restaurantsProvider = FutureProvider<List<Restaurant>>((ref) async {
  return ref.watch(getRestaurantsUseCaseProvider).call();
});

class FavoritesController extends StateNotifier<AsyncValue<Set<String>>> {
  FavoritesController() : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(FavoritesStore.instance.load);
  }

  Future<void> toggle(String id) async {
    final previous = state;
    final current = state.valueOrNull ?? <String>{};
    final next = {...current};
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = AsyncValue.data(next);
    try {
      await FavoritesStore.instance.toggle(id);
      final refreshed = await FavoritesStore.instance.load();
      state = AsyncValue.data(refreshed);
    } catch (error, stackTrace) {
      state = previous;
      state = AsyncValue.error(error, stackTrace);
    }
  }
}

final favoritesControllerProvider =
    StateNotifierProvider<FavoritesController, AsyncValue<Set<String>>>((ref) {
      return FavoritesController();
    });

final profileMetricsProvider = FutureProvider<ProfileMetrics>((ref) async {
  ref.watch(favoritesControllerProvider);
  return ref.watch(profileGatewayProvider).loadMetrics();
});

final paymentHistoryProvider = FutureProvider<List<PaymentRecord>>((ref) async {
  return ref.watch(paymentServiceProvider).history();
});

final supportTicketsProvider = FutureProvider<List<SupportTicket>>((ref) async {
  return SupportTicketStore.instance.load();
});

final reservationHistoryProvider = FutureProvider<List<ReservationRecord>>((
  ref,
) async {
  return ref.watch(restaurantRepositoryProvider).fetchReservations();
});

final pendingSyncCountProvider = FutureProvider<int>((ref) async {
  return ref.watch(restaurantRepositoryProvider).pendingSyncCount();
});

final ownerActionStatusProvider =
    StateNotifierProvider<ActionStatusController, Set<String>>((ref) {
      return ActionStatusController();
    });

final adminActionStatusProvider =
    StateNotifierProvider<ActionStatusController, Set<String>>((ref) {
      return ActionStatusController();
    });

final cityRestaurantDiscoveryProvider = StateNotifierProvider.autoDispose
    .family<RestaurantDiscoveryController, RestaurantDiscoveryState, String>((
      ref,
      cityKey,
    ) {
      return RestaurantDiscoveryController();
    });

final bookingDraftProvider = StateNotifierProvider.autoDispose
    .family<BookingDraftController, BookingDraftState, String>((ref, restaurantId) {
      return BookingDraftController();
    });

class OwnerDashboardActions extends Notifier<void> {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void build() {}

  Future<void> _ensureOwnerAccess(String restaurantId) async {
    final user = ref.read(authServiceProvider).currentUser;
    final role = await ref.read(currentUserRoleProvider.future);
    if (role == AppUserRole.admin) return;
    if (role != AppUserRole.owner || user == null) {
      throw const AppException('Bu emeliyyat yalniz sahibkar ucundur.');
    }
    final restaurants = await ref.read(ownedRestaurantsProvider.future);
    final hasAccess = restaurants.any((restaurant) => restaurant.id == restaurantId);
    if (!hasAccess) {
      throw const AppException('Bu restoran size aid deyil.');
    }
  }

  Future<String?> submitOwnerRestaurant(RestaurantSubmission submission) async {
    ref
        .read(ownerActionStatusProvider.notifier)
        .start(OwnerDashboardActionKeys.submitOwner);
    try {
      final message = await ref
          .read(restaurantRepositoryProvider)
          .addSubmission(submission);
      await ref.read(notificationServiceProvider).showNewRestaurantNotification(
        city: submission.city,
        restaurantName: submission.restaurant,
      );
      ref.invalidate(ownerDashboardDataProvider);
      return message;
    } finally {
      ref
          .read(ownerActionStatusProvider.notifier)
          .stop(OwnerDashboardActionKeys.submitOwner);
    }
  }

  Future<String?> updateMenu({
    required String restaurantId,
    required List<MenuItem> menu,
  }) async {
    ref
        .read(ownerActionStatusProvider.notifier)
        .start(OwnerDashboardActionKeys.updateMenu);
    try {
      await _ensureOwnerAccess(restaurantId);
      final message = await ref.read(restaurantRepositoryProvider).updateMenu(
        restaurantId,
        menu,
      );
      ref.invalidate(ownerDashboardDataProvider);
      return message;
    } finally {
      ref
          .read(ownerActionStatusProvider.notifier)
          .stop(OwnerDashboardActionKeys.updateMenu);
    }
  }

  Future<String?> updateImages({
    required String restaurantId,
    required List<String> images,
  }) async {
    ref
        .read(ownerActionStatusProvider.notifier)
        .start(OwnerDashboardActionKeys.updateImages);
    try {
      await _ensureOwnerAccess(restaurantId);
      final message = await ref.read(restaurantRepositoryProvider).updateImages(
        restaurantId,
        images,
      );
      ref.invalidate(ownerDashboardDataProvider);
      return message;
    } finally {
      ref
          .read(ownerActionStatusProvider.notifier)
          .stop(OwnerDashboardActionKeys.updateImages);
    }
  }

  Future<String?> updateQrMenuUrl({
    required String restaurantId,
    required String qrMenuUrl,
  }) async {
    ref.read(ownerActionStatusProvider.notifier).start('updateQrMenuUrl');
    try {
      await _ensureOwnerAccess(restaurantId);
      final message = await ref
          .read(restaurantRepositoryProvider)
          .updateQrMenuUrl(restaurantId, qrMenuUrl);
      ref.invalidate(ownerDashboardDataProvider);
      return message;
    } finally {
      ref.read(ownerActionStatusProvider.notifier).stop('updateQrMenuUrl');
    }
  }

  Future<String?> updatePriceRange({
    required String restaurantId,
    required String priceRange,
  }) async {
    ref
        .read(ownerActionStatusProvider.notifier)
        .start(OwnerDashboardActionKeys.updatePrice);
    try {
      await _ensureOwnerAccess(restaurantId);
      final message = await ref
          .read(restaurantRepositoryProvider)
          .updatePriceRange(
        restaurantId,
        priceRange,
      );
      ref.invalidate(ownerDashboardDataProvider);
      return message;
    } finally {
      ref
          .read(ownerActionStatusProvider.notifier)
          .stop(OwnerDashboardActionKeys.updatePrice);
    }
  }

  Future<String?> updateAvailability({
    required String restaurantId,
    required Map<String, bool> availability,
  }) async {
    ref
        .read(ownerActionStatusProvider.notifier)
        .start(OwnerDashboardActionKeys.updateAvailability);
    try {
      await _ensureOwnerAccess(restaurantId);
      final message = await ref
          .read(restaurantRepositoryProvider)
          .updateAvailability(
        restaurantId,
        availability,
      );
      ref.invalidate(ownerDashboardDataProvider);
      return message;
    } finally {
      ref
          .read(ownerActionStatusProvider.notifier)
          .stop(OwnerDashboardActionKeys.updateAvailability);
    }
  }

  Future<void> updateReviewReply({
    required String restaurantId,
    required DateTime reviewCreatedAt,
    required String reviewer,
    required String comment,
    required String ownerReply,
  }) async {
    ref
        .read(ownerActionStatusProvider.notifier)
        .start(OwnerDashboardActionKeys.reviewReply);
    try {
      await _ensureOwnerAccess(restaurantId);
      await ref.read(restaurantRepositoryProvider).updateReviewReply(
        restaurantId: restaurantId,
        reviewCreatedAt: reviewCreatedAt,
        reviewer: reviewer,
        comment: comment,
        ownerReply: ownerReply,
      );
      ref.invalidate(ownerDashboardDataProvider);
      ref.invalidate(restaurantsProvider);
    } finally {
      ref
          .read(ownerActionStatusProvider.notifier)
          .stop(OwnerDashboardActionKeys.reviewReply);
    }
  }

  Future<String> runMetadataBackfill() async {
    ref.read(ownerActionStatusProvider.notifier).start('metadataBackfill');
    try {
      final callable = _functions.httpsCallable('backfillRestaurantMetadata');
      String lastId = '';
      var totalProcessed = 0;
      var done = false;

      while (!done) {
        final response = await callable.call(<String, dynamic>{
          'limit': 50,
          if (lastId.isNotEmpty) 'startAfterId': lastId,
        });
        final data = Map<String, dynamic>.from(
          (response.data as Map?)?.cast<String, dynamic>() ?? const {},
        );
        totalProcessed += (data['processed'] as num?)?.toInt() ?? 0;
        lastId = (data['lastId'] as String?) ?? lastId;
        done = data['done'] as bool? ?? true;
      }

      ref.invalidate(ownerDashboardDataProvider);
      ref.invalidate(restaurantsProvider);
      return 'Metadata backfill tamamlandi: $totalProcessed restoran';
    } on FirebaseFunctionsException catch (error) {
      if (error.code == 'internal' ||
          error.code == 'unavailable' ||
          error.code == 'unknown') {
        final message = await _runMetadataBackfillClientSide();
        ref.invalidate(ownerDashboardDataProvider);
        ref.invalidate(restaurantsProvider);
        return '$message (lokal fallback)';
      }
      throw AppException(
        error.message ?? 'Metadata backfill ishlemadi.',
        code: error.code,
      );
    } finally {
      ref.read(ownerActionStatusProvider.notifier).stop('metadataBackfill');
    }
  }

  Future<String> _runMetadataBackfillClientSide() async {
    String lastId = '';
    var totalProcessed = 0;
    var done = false;

    while (!done) {
      Query<Map<String, dynamic>> query = _firestore
          .collection('restaurants')
          .orderBy(FieldPath.documentId)
          .limit(50);

      if (lastId.isNotEmpty) {
        query = query.startAfter([lastId]);
      }

      final snapshot = await query.get();
      if (snapshot.docs.isEmpty) {
        break;
      }

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        final data = doc.data();
        batch.set(doc.reference, _buildRestaurantMetadataPatch(data), SetOptions(merge: true));
        totalProcessed += 1;
      }

      await batch.commit();
      lastId = snapshot.docs.last.id;
      done = snapshot.docs.length < 50;
    }

    return 'Metadata backfill tamamlandi: $totalProcessed restoran';
  }

  Map<String, dynamic> _buildRestaurantMetadataPatch(Map<String, dynamic> data) {
    final latitude = _readCoordinate(
      data['latitude'],
      fallback: data['location'] is Map<String, dynamic>
          ? (data['location'] as Map<String, dynamic>)['latitude'] ??
              (data['location'] as Map<String, dynamic>)['lat']
          : null,
    );
    final longitude = _readCoordinate(
      data['longitude'],
      fallback: data['location'] is Map<String, dynamic>
          ? (data['location'] as Map<String, dynamic>)['longitude'] ??
              (data['location'] as Map<String, dynamic>)['lng']
          : null,
    );

    final patch = <String, dynamic>{
      'searchKeywords': _buildSearchKeywords(data),
      'openingHoursSummary': data['openingTime'] != null && data['closingTime'] != null
          ? '${data['openingTime']}-${data['closingTime']}'
          : '',
    };

    if (latitude != null && longitude != null) {
      patch['latitude'] = latitude;
      patch['longitude'] = longitude;
      patch['geohash'] = _encodeGeohash(latitude, longitude);
    } else {
      patch['geohash'] = '';
    }

    return patch;
  }

  double? _readCoordinate(Object? value, {Object? fallback}) {
    final source = value ?? fallback;
    if (source is num) {
      return source.toDouble();
    }
    return double.tryParse('$source');
  }

  List<String> _buildSearchKeywords(Map<String, dynamic> data) {
    final tokens = <String>{};

    void addValue(Object? value) {
      final normalized = '$value'
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
          .split(RegExp(r'\s+'))
          .map((token) => token.trim())
          .where((token) => token.length >= 2);
      tokens.addAll(normalized);
    }

    addValue(data['name']);
    addValue(data['city']);
    addValue(data['district']);
    addValue(data['category']);
    addValue(data['environment']);
    addValue(data['description']);
    addValue(data['address']);
    addValue(data['priceRange']);

    final menu = data['menu'];
    if (menu is List) {
      for (final item in menu) {
        if (item is Map) {
          addValue(item['name']);
          addValue(item['description']);
        }
      }
    }

    final sorted = tokens.toList()..sort();
    return sorted;
  }

  String _encodeGeohash(double latitude, double longitude, {int precision = 9}) {
    const base32 = '0123456789bcdefghjkmnpqrstuvwxyz';
    var latRange = [-90.0, 90.0];
    var lonRange = [-180.0, 180.0];
    final buffer = StringBuffer();
    var isEvenBit = true;
    var bit = 0;
    var ch = 0;

    while (buffer.length < precision) {
      if (isEvenBit) {
        final mid = (lonRange[0] + lonRange[1]) / 2;
        if (longitude >= mid) {
          ch |= 1 << (4 - bit);
          lonRange[0] = mid;
        } else {
          lonRange[1] = mid;
        }
      } else {
        final mid = (latRange[0] + latRange[1]) / 2;
        if (latitude >= mid) {
          ch |= 1 << (4 - bit);
          latRange[0] = mid;
        } else {
          latRange[1] = mid;
        }
      }

      isEvenBit = !isEvenBit;
      if (bit < 4) {
        bit += 1;
      } else {
        buffer.write(base32[ch]);
        bit = 0;
        ch = 0;
      }
    }

    return buffer.toString();
  }
}

final ownerDashboardActionsProvider =
    NotifierProvider<OwnerDashboardActions, void>(OwnerDashboardActions.new);

class AdminPanelActions extends Notifier<void> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void build() {}

  Future<void> _writeAuditLog({
    required String action,
    required String targetId,
    required Map<String, dynamic> metadata,
  }) async {
    final user = ref.read(authServiceProvider).currentUser;
    if (user == null) return;
    try {
      await _firestore.collection('adminAuditLogs').add({
        'action': action,
        'targetId': targetId,
        'adminUserId': user.uid,
        'metadata': metadata,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Audit logging should not block admin actions.
    }
  }

  Future<String?> submitRestaurantSubmission(
    RestaurantSubmission submission,
  ) async {
    final message = await ref
        .read(restaurantRepositoryProvider)
        .addSubmission(submission);
    await ref.read(notificationServiceProvider).showNewRestaurantNotification(
      city: submission.city,
      restaurantName: submission.restaurant,
    );
    ref.invalidate(adminSubmissionsProvider);
    return message;
  }

  Future<void> approveSubmission(RestaurantSubmission submission) async {
    ref.read(adminActionStatusProvider.notifier).start('submissionApprove');
    try {
      final user = ref.read(authServiceProvider).currentUser;
      await ref.read(restaurantRepositoryProvider).approveSubmission(
            submission: submission,
            reviewedBy: user?.uid ?? 'admin',
          );
      await _writeAuditLog(
        action: 'submission_approved',
        targetId: submission.id,
        metadata: {
          'restaurant': submission.restaurant,
          'city': submission.city,
        },
      );
      await ref.read(notificationServiceProvider).showSubmissionDecisionNotification(
            restaurantName: submission.restaurant,
            approved: true,
          );
      ref.invalidate(adminSubmissionsProvider);
      ref.invalidate(adminRestaurantsProvider);
    } finally {
      ref.read(adminActionStatusProvider.notifier).stop('submissionApprove');
    }
  }

  Future<void> rejectSubmission(
    RestaurantSubmission submission, {
    String note = '',
  }) async {
    ref.read(adminActionStatusProvider.notifier).start('submissionReject');
    try {
      final user = ref.read(authServiceProvider).currentUser;
      await ref.read(restaurantRepositoryProvider).rejectSubmission(
            submission: submission,
            reviewedBy: user?.uid ?? 'admin',
            note: note,
          );
      await _writeAuditLog(
        action: 'submission_rejected',
        targetId: submission.id,
        metadata: {
          'restaurant': submission.restaurant,
          'city': submission.city,
          'note': note,
        },
      );
      await ref.read(notificationServiceProvider).showSubmissionDecisionNotification(
            restaurantName: submission.restaurant,
            approved: false,
          );
      ref.invalidate(adminSubmissionsProvider);
    } finally {
      ref.read(adminActionStatusProvider.notifier).stop('submissionReject');
    }
  }

  Future<void> setRestaurantActive({
    required Restaurant restaurant,
    required bool isActive,
  }) async {
    ref.read(adminActionStatusProvider.notifier).start('restaurantStatus');
    try {
      await ref.read(restaurantRepositoryProvider).setRestaurantActive(
            restaurantId: restaurant.id,
            isActive: isActive,
          );
      await _writeAuditLog(
        action: isActive ? 'restaurant_reactivated' : 'restaurant_archived',
        targetId: restaurant.id,
        metadata: {
          'restaurant': restaurant.name,
          'city': restaurant.city,
        },
      );
      ref.invalidate(adminRestaurantsProvider);
    } finally {
      ref.read(adminActionStatusProvider.notifier).stop('restaurantStatus');
    }
  }

  Future<void> updateSponsorship({
    required Restaurant restaurant,
    required bool isSponsored,
    required String tier,
    required String label,
  }) async {
    ref.read(adminActionStatusProvider.notifier).start('sponsorship');
    try {
      if (isSponsored) {
        await ref.read(paymentServiceProvider).purchasePromotionPack(
          restaurantId: restaurant.id,
          restaurantName: restaurant.name,
          tier: tier,
          amount: tier == 'gold' ? 79 : 39,
        );
      }
      await ref.read(restaurantRepositoryProvider).updateSponsorship(
        restaurantId: restaurant.id,
        isSponsored: isSponsored,
        tier: tier,
        label: label,
      );
      await _writeAuditLog(
        action: 'sponsorship_updated',
        targetId: restaurant.id,
        metadata: {
          'isSponsored': isSponsored,
          'tier': tier,
          'label': label,
        },
      );
      ref.invalidate(adminRestaurantsProvider);
    } finally {
      ref.read(adminActionStatusProvider.notifier).stop('sponsorship');
    }
  }

  Future<String?> updateMenu({
    required String restaurantId,
    required List<MenuItem> menu,
  }) async {
    ref.read(adminActionStatusProvider.notifier).start('menu');
    try {
      final message = await ref.read(restaurantRepositoryProvider).updateMenu(
        restaurantId,
        menu,
      );
      await _writeAuditLog(
        action: 'menu_updated',
        targetId: restaurantId,
        metadata: {'itemCount': menu.length},
      );
      ref.invalidate(adminRestaurantsProvider);
      return message;
    } finally {
      ref.read(adminActionStatusProvider.notifier).stop('menu');
    }
  }

  Future<String?> updateImages({
    required String restaurantId,
    required List<String> images,
  }) async {
    ref.read(adminActionStatusProvider.notifier).start('images');
    try {
      final message = await ref.read(restaurantRepositoryProvider).updateImages(
        restaurantId,
        images,
      );
      await _writeAuditLog(
        action: 'images_updated',
        targetId: restaurantId,
        metadata: {'imageCount': images.length},
      );
      ref.invalidate(adminRestaurantsProvider);
      return message;
    } finally {
      ref.read(adminActionStatusProvider.notifier).stop('images');
    }
  }

  Future<String?> updatePriceRange({
    required String restaurantId,
    required String priceRange,
  }) async {
    ref.read(adminActionStatusProvider.notifier).start('price');
    try {
      final message = await ref
          .read(restaurantRepositoryProvider)
          .updatePriceRange(
        restaurantId,
        priceRange,
      );
      await _writeAuditLog(
        action: 'price_updated',
        targetId: restaurantId,
        metadata: {'priceRange': priceRange},
      );
      ref.invalidate(adminRestaurantsProvider);
      return message;
    } finally {
      ref.read(adminActionStatusProvider.notifier).stop('price');
    }
  }

  Future<String?> updateAvailability({
    required String restaurantId,
    required Map<String, bool> availability,
  }) async {
    ref.read(adminActionStatusProvider.notifier).start('availability');
    try {
      final message = await ref
          .read(restaurantRepositoryProvider)
          .updateAvailability(
        restaurantId,
        availability,
      );
      await _writeAuditLog(
        action: 'availability_updated',
        targetId: restaurantId,
        metadata: {'slotCount': availability.length},
      );
      ref.invalidate(adminRestaurantsProvider);
      return message;
    } finally {
      ref.read(adminActionStatusProvider.notifier).stop('availability');
    }
  }
}

final adminPanelActionsProvider =
    NotifierProvider<AdminPanelActions, void>(AdminPanelActions.new);

final adminSubmissionsProvider =
    FutureProvider<List<RestaurantSubmission>>((ref) async {
      return ref.watch(restaurantRepositoryProvider).fetchAdminSubmissions();
    });

final adminRestaurantsProvider = FutureProvider<List<Restaurant>>((ref) async {
  return ref.watch(restaurantRepositoryProvider).fetchAll();
});

final apiMonitorEntriesProvider =
    FutureProvider<Map<String, ApiMonitorEntry>>((ref) async {
      return ApiMonitorStore.instance.load();
    });

class OwnerDashboardData {
  const OwnerDashboardData({
    required this.restaurants,
    required this.recentSubmissions,
    required this.recentReservations,
    required this.metrics,
    required this.fcmToken,
    required this.hasMoreReservations,
    this.nextReservationCursor,
  });

  final List<Restaurant> restaurants;
  final List<RestaurantSubmission> recentSubmissions;
  final List<ReservationRecord> recentReservations;
  final ProfileMetrics metrics;
  final String? fcmToken;
  final bool hasMoreReservations;
  final DateTime? nextReservationCursor;
}

class _OwnerDashboardScope {
  const _OwnerDashboardScope({
    required this.role,
    required this.authUser,
    required this.restaurants,
  });

  final AppUserRole role;
  final User? authUser;
  final List<Restaurant> restaurants;

  Set<String> get restaurantIds => restaurants.map((restaurant) => restaurant.id).toSet();

  Set<String> get restaurantKeys => restaurants
      .map((restaurant) => '${restaurant.name.toLowerCase()}|${restaurant.city.toLowerCase()}')
      .toSet();
}

class _OwnerReservationBatch {
  const _OwnerReservationBatch({
    required this.items,
    required this.hasMore,
    this.nextCursor,
  });

  final List<ReservationRecord> items;
  final bool hasMore;
  final DateTime? nextCursor;
}

Future<_OwnerDashboardScope> _loadOwnerDashboardScope(Ref ref) async {
  final repository = ref.watch(restaurantRepositoryProvider);
  final authUser = ref.watch(authServiceProvider).currentUser;
  final role = await ref.watch(currentUserRoleProvider.future);
  List<Restaurant> restaurants;
  try {
    if (role == AppUserRole.admin) {
      restaurants = await repository.fetchAll().timeout(const Duration(seconds: 4));
    } else if (role == AppUserRole.owner && authUser != null) {
      restaurants = await ref
          .watch(ownedRestaurantsProvider.future)
          .timeout(const Duration(seconds: 4));
    } else {
      restaurants = const <Restaurant>[];
    }
  } catch (_) {
    restaurants = const <Restaurant>[];
  }
  return _OwnerDashboardScope(
    role: role,
    authUser: authUser,
    restaurants: restaurants,
  );
}

Future<List<RestaurantSubmission>> _loadOwnerDashboardSubmissions(
  _OwnerDashboardScope scope,
) async {
  List<RestaurantSubmission> submissions;
  try {
    submissions = await RestaurantSubmissionStore.instance
        .load()
        .timeout(const Duration(seconds: 2));
  } catch (_) {
    submissions = const <RestaurantSubmission>[];
  }

  if (scope.role == AppUserRole.owner) {
    submissions = submissions.where((submission) {
      final key = '${submission.restaurant.toLowerCase()}|${submission.city.toLowerCase()}';
      return scope.restaurantKeys.contains(key);
    }).toList();
  } else if (scope.role != AppUserRole.admin) {
    final normalizedEmail = (scope.authUser?.email ?? '').trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      submissions = const <RestaurantSubmission>[];
    } else {
      submissions = submissions.where((submission) {
        return submission.email.trim().toLowerCase() == normalizedEmail;
      }).toList();
    }
  }
  return submissions.take(5).toList();
}

Future<_OwnerReservationBatch> _loadOwnerDashboardReservations(
  Ref ref,
  _OwnerDashboardScope scope, {
  required int reservationLimit,
}) async {
  final repository = ref.watch(restaurantRepositoryProvider);
  try {
    if (scope.role == AppUserRole.owner) {
      final collected = <ReservationRecord>[];
      DateTime? cursor;
      var keepLoading = true;
      while (collected.length < reservationLimit + 1 && keepLoading) {
        final page = await repository.fetchReservations(
          limit: reservationLimit + 1,
          startAfterCreatedAt: cursor,
        );
        if (page.isEmpty) {
          keepLoading = false;
          break;
        }
        cursor = page.last.createdAt;
        collected.addAll(
          page.where((reservation) => scope.restaurantIds.contains(reservation.restaurantId)),
        );
        keepLoading = page.length > reservationLimit;
      }
      final hasMore = collected.length > reservationLimit || keepLoading;
      return _OwnerReservationBatch(
        items: collected.take(reservationLimit).toList(),
        hasMore: hasMore,
        nextCursor: hasMore ? cursor : null,
      );
    }

    final reservations = await repository
        .fetchReservations(limit: reservationLimit + 1)
        .timeout(const Duration(seconds: 2));
    final hasMore = reservations.length > reservationLimit;
    return _OwnerReservationBatch(
      items: reservations.take(reservationLimit).toList(),
      hasMore: hasMore,
      nextCursor: hasMore && reservations.isNotEmpty ? reservations.last.createdAt : null,
    );
  } catch (_) {
    return const _OwnerReservationBatch(items: [], hasMore: false);
  }
}

Future<ProfileMetrics> _loadOwnerDashboardMetrics() async {
  try {
    return await ProfileAnalytics.instance.loadMetrics().timeout(
      const Duration(seconds: 2),
    );
  } catch (_) {
    return const ProfileMetrics(
      favoriteCount: 0,
      reservationCount: 0,
      reviewCount: 0,
      averageRating: 0,
      recentReviews: [],
      recentReservations: [],
      recentFavorites: [],
    );
  }
}

Future<String?> _loadOwnerDashboardToken(Ref ref) async {
  try {
    return await ref
        .watch(notificationServiceProvider)
        .getToken()
        .timeout(const Duration(seconds: 3));
  } catch (_) {
    return null;
  }
}

Future<OwnerDashboardData> _loadOwnerDashboardData(
  Ref ref, {
  int reservationLimit = 24,
}) async {
  final scope = await _loadOwnerDashboardScope(ref);
  final restaurants = scope.restaurants;
  final submissions = await _loadOwnerDashboardSubmissions(scope);
  final reservationBatch = await _loadOwnerDashboardReservations(
    ref,
    scope,
    reservationLimit: reservationLimit,
  );
  final metrics = await _loadOwnerDashboardMetrics();
  final token = await _loadOwnerDashboardToken(ref);
  return OwnerDashboardData(
    restaurants: restaurants,
    recentSubmissions: submissions,
    recentReservations: reservationBatch.items,
    metrics: metrics,
    fcmToken: token,
    hasMoreReservations: reservationBatch.hasMore,
    nextReservationCursor: reservationBatch.nextCursor,
  );
}

final ownerDashboardDataProvider = FutureProvider<OwnerDashboardData>((ref) async {
  return _loadOwnerDashboardData(ref);
});

final ownerDashboardLiveDataProvider =
    StreamProvider<OwnerDashboardData>((ref) async* {
  final authUser = ref.watch(authServiceProvider).currentUser;
  final role = await ref.watch(currentUserRoleProvider.future);

  Query<Map<String, dynamic>> restaurantsQuery =
      FirebaseFirestore.instance.collection('restaurants');
  if (role == AppUserRole.owner && authUser != null) {
    restaurantsQuery = restaurantsQuery.where('ownerId', isEqualTo: authUser.uid);
  }

  final controller = StreamController<OwnerDashboardData>();
  Future<void> emit() async {
    try {
      final data = await _loadOwnerDashboardData(ref);
      if (!controller.isClosed) {
        controller.add(data);
      }
    } catch (error, stackTrace) {
      if (!controller.isClosed) {
        controller.addError(error, stackTrace);
      }
    }
  }

  final subs = <StreamSubscription<dynamic>>[
    restaurantsQuery.snapshots().listen((_) => emit()),
    FirebaseFirestore.instance
        .collection('restaurantSubmissions')
        .snapshots()
        .listen((_) => emit()),
    FirebaseFirestore.instance
        .collectionGroup('reservations')
        .snapshots()
        .listen((_) => emit()),
    FirebaseFirestore.instance
        .collectionGroup('reviews')
        .snapshots()
        .listen((_) => emit()),
    FirebaseFirestore.instance
        .collectionGroup('supportTickets')
        .snapshots()
        .listen((_) => emit()),
  ];

  ref.onDispose(() async {
    for (final sub in subs) {
      await sub.cancel();
    }
    await controller.close();
  });

  await emit();
  yield* controller.stream;
});
