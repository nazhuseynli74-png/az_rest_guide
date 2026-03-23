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
import '../data/theme_store.dart';
import '../domain/app_contracts.dart';
import '../domain/app_use_cases.dart';
import '../features/auth/data/auth_service.dart';
import '../models/reservation_record.dart';
import '../models/payment_record.dart';
import '../models/menu_item.dart';
import '../models/restaurant.dart';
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

final loyaltyStoreProvider = Provider<LoyaltyStore>((ref) {
  return LoyaltyStore.instance;
});

final growthStoreProvider = Provider<GrowthStore>((ref) {
  return GrowthStore.instance;
});

final growthProfileProvider = FutureProvider<GrowthProfile>((ref) async {
  return ref.watch(growthStoreProvider).load();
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

  Future<String?> submitOwnerRestaurant(RestaurantSubmission submission) async {
    ref.read(ownerActionStatusProvider.notifier).start('submitOwner');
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
      ref.read(ownerActionStatusProvider.notifier).stop('submitOwner');
    }
  }

  Future<String?> updateMenu({
    required String restaurantId,
    required List<MenuItem> menu,
  }) async {
    ref.read(ownerActionStatusProvider.notifier).start('updateMenu');
    try {
      final message = await ref.read(restaurantRepositoryProvider).updateMenu(
        restaurantId,
        menu,
      );
      ref.invalidate(ownerDashboardDataProvider);
      return message;
    } finally {
      ref.read(ownerActionStatusProvider.notifier).stop('updateMenu');
    }
  }

  Future<String?> updateImages({
    required String restaurantId,
    required List<String> images,
  }) async {
    ref.read(ownerActionStatusProvider.notifier).start('updateImages');
    try {
      final message = await ref.read(restaurantRepositoryProvider).updateImages(
        restaurantId,
        images,
      );
      ref.invalidate(ownerDashboardDataProvider);
      return message;
    } finally {
      ref.read(ownerActionStatusProvider.notifier).stop('updateImages');
    }
  }

  Future<String?> updatePriceRange({
    required String restaurantId,
    required String priceRange,
  }) async {
    ref.read(ownerActionStatusProvider.notifier).start('updatePrice');
    try {
      final message = await ref
          .read(restaurantRepositoryProvider)
          .updatePriceRange(
        restaurantId,
        priceRange,
      );
      ref.invalidate(ownerDashboardDataProvider);
      return message;
    } finally {
      ref.read(ownerActionStatusProvider.notifier).stop('updatePrice');
    }
  }

  Future<String?> updateAvailability({
    required String restaurantId,
    required Map<String, bool> availability,
  }) async {
    ref.read(ownerActionStatusProvider.notifier).start('updateAvailability');
    try {
      final message = await ref
          .read(restaurantRepositoryProvider)
          .updateAvailability(
        restaurantId,
        availability,
      );
      ref.invalidate(ownerDashboardDataProvider);
      return message;
    } finally {
      ref.read(ownerActionStatusProvider.notifier).stop('updateAvailability');
    }
  }

  Future<void> updateReviewReply({
    required String restaurantId,
    required DateTime reviewCreatedAt,
    required String reviewer,
    required String comment,
    required String ownerReply,
  }) async {
    ref.read(ownerActionStatusProvider.notifier).start('reviewReply');
    try {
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
      ref.read(ownerActionStatusProvider.notifier).stop('reviewReply');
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
  @override
  void build() {}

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
  });

  final List<Restaurant> restaurants;
  final List<RestaurantSubmission> recentSubmissions;
  final List<ReservationRecord> recentReservations;
  final ProfileMetrics metrics;
  final String? fcmToken;
}

final ownerDashboardDataProvider = FutureProvider<OwnerDashboardData>((ref) async {
  final repository = ref.watch(restaurantRepositoryProvider);
  List<Restaurant> restaurants;
  List<RestaurantSubmission> submissions;
  List<ReservationRecord> reservations;
  ProfileMetrics metrics;

  try {
    restaurants = await repository.fetchAll().timeout(const Duration(seconds: 4));
  } catch (_) {
    restaurants = const <Restaurant>[];
  }

  try {
    submissions = await RestaurantSubmissionStore.instance
        .load()
        .timeout(const Duration(seconds: 2));
  } catch (_) {
    submissions = const <RestaurantSubmission>[];
  }

  try {
    reservations = await repository.fetchReservations().timeout(
      const Duration(seconds: 2),
    );
  } catch (_) {
    reservations = const <ReservationRecord>[];
  }

  try {
    metrics = await ProfileAnalytics.instance.loadMetrics().timeout(
      const Duration(seconds: 2),
    );
  } catch (_) {
    metrics = const ProfileMetrics(
      favoriteCount: 0,
      reservationCount: 0,
      reviewCount: 0,
      averageRating: 0,
      recentReviews: [],
      recentReservations: [],
      recentFavorites: [],
    );
  }

  String? token;
  try {
    token = await ref
        .watch(notificationServiceProvider)
        .getToken()
        .timeout(const Duration(seconds: 3));
  } catch (_) {
    token = null;
  }
  return OwnerDashboardData(
    restaurants: restaurants,
    recentSubmissions: submissions.take(5).toList(),
    recentReservations: reservations.take(5).toList(),
    metrics: metrics,
    fcmToken: token,
  );
});
