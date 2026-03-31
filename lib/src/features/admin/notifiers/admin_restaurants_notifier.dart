import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../models/menu_item.dart';
import '../../../models/restaurant.dart';
import '../../../utils/app_exception.dart';

class AdminRestaurantsState {
  const AdminRestaurantsState({
    this.restaurants = const [],
    this.selectedRestaurant,
    this.isLoading = true,
    this.nameFilter = '',
    this.cityFilter = '',
    this.draftMenu = const [],
    this.draftImages = const [],
    this.isSponsored = false,
    this.sponsorshipTier = 'silver',
    this.sponsorshipLabel = '',
    this.error,
  });

  final List<Restaurant> restaurants;
  final Restaurant? selectedRestaurant;
  final bool isLoading;
  final String nameFilter;
  final String cityFilter;
  final List<MenuItem> draftMenu;
  final List<String> draftImages;
  final bool isSponsored;
  final String sponsorshipTier;
  final String sponsorshipLabel;
  final String? error;

  List<Restaurant> get filtered {
    final n = nameFilter.trim().toLowerCase();
    final c = cityFilter.trim().toLowerCase();
    return restaurants.where((r) {
      final matchN = n.isEmpty || r.name.toLowerCase().contains(n);
      final matchC = c.isEmpty || r.city.toLowerCase().contains(c);
      return matchN && matchC;
    }).toList();
  }

  AdminRestaurantsState copyWith({
    List<Restaurant>? restaurants,
    Restaurant? Function()? selectedRestaurant,
    bool? isLoading,
    String? nameFilter,
    String? cityFilter,
    List<MenuItem>? draftMenu,
    List<String>? draftImages,
    bool? isSponsored,
    String? sponsorshipTier,
    String? sponsorshipLabel,
    String? Function()? error,
  }) {
    return AdminRestaurantsState(
      restaurants: restaurants ?? this.restaurants,
      selectedRestaurant: selectedRestaurant != null
          ? selectedRestaurant()
          : this.selectedRestaurant,
      isLoading: isLoading ?? this.isLoading,
      nameFilter: nameFilter ?? this.nameFilter,
      cityFilter: cityFilter ?? this.cityFilter,
      draftMenu: draftMenu ?? this.draftMenu,
      draftImages: draftImages ?? this.draftImages,
      isSponsored: isSponsored ?? this.isSponsored,
      sponsorshipTier: sponsorshipTier ?? this.sponsorshipTier,
      sponsorshipLabel: sponsorshipLabel ?? this.sponsorshipLabel,
      error: error != null ? error() : this.error,
    );
  }
}

final adminRestaurantsNotifierProvider =
    NotifierProvider<AdminRestaurantsNotifier, AdminRestaurantsState>(
  AdminRestaurantsNotifier.new,
);

class AdminRestaurantsNotifier extends Notifier<AdminRestaurantsState> {
  @override
  AdminRestaurantsState build() => const AdminRestaurantsState();

  Future<void> load() async {
    state = state.copyWith(isLoading: true, error: () => null);
    try {
      ref.invalidate(adminRestaurantsProvider);
      final list = await ref.read(adminRestaurantsProvider.future);
      final nextSelected = _resolveSelected(list, state.selectedRestaurant?.id);
      state = state.copyWith(
        restaurants: list,
        isLoading: false,
        selectedRestaurant: () => nextSelected,
      );
      _syncSponsorshipFromSelected();
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, error: () => e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: () => e.toString());
    }
  }

  void selectRestaurant(Restaurant? r) {
    final changed = r?.id != state.selectedRestaurant?.id;
    state = state.copyWith(
      selectedRestaurant: () => r,
      draftMenu: changed ? [] : null,
      draftImages: changed ? [] : null,
    );
    _syncSponsorshipFromSelected();
  }

  void setNameFilter(String v) => state = state.copyWith(nameFilter: v);
  void setCityFilter(String v) => state = state.copyWith(cityFilter: v);

  // ── Draft menu ──────────────────────────────────────────────────────────────

  void addDraftMenuItem(MenuItem item) {
    state = state.copyWith(draftMenu: [...state.draftMenu, item]);
  }

  void removeDraftMenuItem(MenuItem item) {
    state = state.copyWith(
        draftMenu: state.draftMenu.where((m) => m != item).toList());
  }

  void clearDraftMenu() => state = state.copyWith(draftMenu: []);

  Future<String?> submitMenu() async {
    final r = state.selectedRestaurant;
    if (r == null || state.draftMenu.isEmpty) return null;
    final msg = await ref.read(adminPanelActionsProvider.notifier).updateMenu(
      restaurantId: r.id,
      menu: List.from(state.draftMenu),
    );
    clearDraftMenu();
    await load();
    return msg;
  }

  // ── Draft images ────────────────────────────────────────────────────────────

  void addDraftImage(String url) {
    if (!state.draftImages.contains(url)) {
      state = state.copyWith(draftImages: [...state.draftImages, url]);
    }
  }

  void removeDraftImage(String url) {
    state = state.copyWith(
        draftImages: state.draftImages.where((u) => u != url).toList());
  }

  Future<String?> submitImages() async {
    final r = state.selectedRestaurant;
    if (r == null || state.draftImages.isEmpty) return null;
    final msg = await ref.read(adminPanelActionsProvider.notifier).updateImages(
      restaurantId: r.id,
      images: List.from(state.draftImages),
    );
    state = state.copyWith(draftImages: []);
    await load();
    return msg;
  }

  // ── Sponsorship ─────────────────────────────────────────────────────────────

  void setSponsored(bool v) => state = state.copyWith(isSponsored: v);
  void setSponsorshipTier(String v) => state = state.copyWith(sponsorshipTier: v);
  void setSponsorshipLabel(String v) => state = state.copyWith(sponsorshipLabel: v);

  Future<void> submitSponsorship() async {
    final r = state.selectedRestaurant;
    if (r == null) return;
    await ref.read(adminPanelActionsProvider.notifier).updateSponsorship(
      restaurant: r,
      isSponsored: state.isSponsored,
      tier: state.sponsorshipTier,
      label: state.sponsorshipLabel,
    );
    await load();
  }

  // ── Active toggle ────────────────────────────────────────────────────────────

  Future<void> toggleActive() async {
    final r = state.selectedRestaurant;
    if (r == null) return;
    await ref.read(adminPanelActionsProvider.notifier).setRestaurantActive(
      restaurant: r,
      isActive: !r.isActive,
    );
    await load();
  }

  // ── Price / Availability ─────────────────────────────────────────────────────

  Future<String?> updatePriceRange(String priceRange) async {
    final r = state.selectedRestaurant;
    if (r == null) return null;
    final msg = await ref
        .read(adminPanelActionsProvider.notifier)
        .updatePriceRange(restaurantId: r.id, priceRange: priceRange);
    await load();
    return msg;
  }

  Future<String?> updateAvailability(Map<String, bool> availability) async {
    final r = state.selectedRestaurant;
    if (r == null) return null;
    final msg = await ref
        .read(adminPanelActionsProvider.notifier)
        .updateAvailability(restaurantId: r.id, availability: availability);
    await load();
    return msg;
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  void _syncSponsorshipFromSelected() {
    final r = state.selectedRestaurant;
    if (r == null) {
      state = state.copyWith(
        isSponsored: false,
        sponsorshipTier: 'silver',
        sponsorshipLabel: '',
      );
      return;
    }
    state = state.copyWith(
      isSponsored: r.isSponsored,
      sponsorshipTier: r.sponsorshipTier,
      sponsorshipLabel: r.sponsorshipLabel,
    );
  }

  Restaurant? _resolveSelected(List<Restaurant> list, String? previousId) {
    if (list.isEmpty) return null;
    if (previousId == null) return list.first;
    for (final r in list) {
      if (r.id == previousId) return r;
    }
    return list.first;
  }
}
