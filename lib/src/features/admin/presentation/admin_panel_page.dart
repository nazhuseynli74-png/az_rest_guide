import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../data/api_monitor_store.dart';
import '../../../data/cities.dart';
import '../../../data/profile_analytics.dart';
import '../../../data/restaurant_submission_store.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/menu_item.dart';
import '../../../models/restaurant.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/app_exception.dart';
import '../../../widgets/app_network_image.dart';
import '../../../widgets/shimmer_loading.dart';

class _RestaurantDashboardItem {
  const _RestaurantDashboardItem({
    required this.restaurant,
    required this.value,
    this.subtitle,
  });

  final Restaurant restaurant;
  final int value;
  final String? subtitle;
}

class _AdminDashboardMetrics {
  const _AdminDashboardMetrics({
    this.mostViewed,
    this.mostReserved,
    this.topRated,
    this.totalViews = 0,
    this.totalReservations = 0,
    this.activeRestaurants = 0,
    this.averageRating = 0,
    this.weeklyViews = const [],
    this.weeklyReservations = const [],
  });

  final _RestaurantDashboardItem? mostViewed;
  final _RestaurantDashboardItem? mostReserved;
  final _RestaurantDashboardItem? topRated;
  final int totalViews;
  final int totalReservations;
  final int activeRestaurants;
  final double averageRating;
  final List<int> weeklyViews;
  final List<int> weeklyReservations;
}

class _DashboardLegendChip extends StatelessWidget {
  const _DashboardLegendChip({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class AdminPanelPage extends ConsumerStatefulWidget {
  const AdminPanelPage({super.key, this.initialCity});

  final String? initialCity;

  @override
  ConsumerState<AdminPanelPage> createState() => _AdminPanelPageState();
}

class _AdminPanelPageState extends ConsumerState<AdminPanelPage> {
  static final _emailRegExp = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
  static final _zipCodeRegExp = RegExp(r'^(?:AZ)?\d{4}$', caseSensitive: false);
  static const _cityDistrictSeparator = ' • ';
  static const int _districtChipLimit = 6;

  final _formKey = GlobalKey<FormState>();
  final _cityController = TextEditingController();
  final _districtController = TextEditingController();
  final _restaurantController = TextEditingController();
  final _categoryController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _menuNameController = TextEditingController();
  final _menuDescriptionController = TextEditingController();
  final _menuPriceController = TextEditingController();
  final _priceRangeController = TextEditingController();
  final _availabilityController = TextEditingController();
  final _addressController = TextEditingController();
  final _zipCodeController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _cityFocusNode = FocusNode();
  final _districtFocusNode = FocusNode();

  final List<MenuItem> _draftMenu = [];
  final List<String> _draftImages = [];
  bool _isSponsored = false;
  String _selectedSponsorshipTier = 'silver';
  final _sponsorshipLabelController = TextEditingController();

  static const _panelColor = AppDesignSystem.surface;
  static const _panelMutedColor = Color(0xFF12110F);
  static const _panelBorderColor = AppDesignSystem.borderSoft;
  static const _panelTextColor = Color(0xFFD1C19B);

  List<RestaurantSubmission> _submissions = [];
  List<Restaurant> _restaurants = [];
  Restaurant? _selectedRestaurant;
  RestaurantSubmission? _highlightedSubmission;
  bool _isLoadingSubmissions = true;
  bool _isLoadingRestaurants = true;
  bool _isLoadingProfileMetrics = true;
  bool _isLoadingMonitorEntries = true;
  bool _isLoadingAdminDashboard = true;
  ProfileMetrics? _profileMetrics;
  Map<String, ApiMonitorEntry> _monitorEntries = const {};
  _AdminDashboardMetrics? _adminDashboardMetrics;
  final List<String> _cityOptions = cities.map((city) => city.name).toList();
  final List<String> _districtOptions = (() {
    final seen = <String>{};
    final options = <String>[];
    for (final city in cities) {
      for (final district in city.districts) {
        if (seen.add(district)) {
          options.add(district);
        }
      }
    }
    return options;
  })();
  late final List<String> _cityDistrictOptions = cities
      .expand<String>(
        (city) => city.districts.map(
          (district) => '${city.name}$_cityDistrictSeparator$district',
        ),
      )
      .toList();

  @override
  void initState() {
    super.initState();
    if (widget.initialCity != null && widget.initialCity!.isNotEmpty) {
      _cityController.text = widget.initialCity!;
    }
    _districtController.addListener(_handleDistrictInputChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadSubmissions();
      _loadRestaurants();
      _loadProfileMetrics();
      _loadMonitorEntries();
      _loadAdminDashboard();
    });
  }

  @override
  void dispose() {
    _cityController.dispose();
    _districtController.removeListener(_handleDistrictInputChange);
    _districtController.dispose();
    _restaurantController.dispose();
    _categoryController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _menuNameController.dispose();
    _menuDescriptionController.dispose();
    _menuPriceController.dispose();
    _priceRangeController.dispose();
    _availabilityController.dispose();
    _sponsorshipLabelController.dispose();
    _addressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _imageUrlController.dispose();
    _cityFocusNode.dispose();
    _districtFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadSubmissions() async {
    setState(() => _isLoadingSubmissions = true);
    try {
      ref.invalidate(adminSubmissionsProvider);
      final stored = await ref.read(adminSubmissionsProvider.future);
      if (!mounted) return;
      setState(() {
        _submissions = stored;
        _isLoadingSubmissions = false;
        final highlightedAt = _highlightedSubmission?.createdAt;
        _highlightedSubmission = highlightedAt == null
            ? (stored.isNotEmpty ? stored.first : null)
            : _findSubmissionByTimestamp(stored, highlightedAt) ??
                (stored.isNotEmpty ? stored.first : null);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingSubmissions = false);
      _showSnackBar(appErrorMessage(error), success: false);
    }
  }

  Future<void> _loadRestaurants() async {
    setState(() => _isLoadingRestaurants = true);
    try {
      ref.invalidate(adminRestaurantsProvider);
      final list = await ref.read(adminRestaurantsProvider.future);
      if (!mounted) return;
      setState(() {
        _restaurants = list;
        _isLoadingRestaurants = false;
        final selectedId = _selectedRestaurant?.id;
        _selectedRestaurant = selectedId == null
            ? (list.isNotEmpty ? list.first : null)
            : _findRestaurantById(list, selectedId) ??
                (list.isNotEmpty ? list.first : null);
        _syncSelectedRestaurantDraft();
      });
      unawaited(_loadMonitorEntries());
      unawaited(_loadAdminDashboard());
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingRestaurants = false);
      _showSnackBar(appErrorMessage(error), success: false);
    }
  }

  Future<void> _loadProfileMetrics() async {
    setState(() => _isLoadingProfileMetrics = true);
    try {
      final metrics = await ref.refresh(profileMetricsProvider.future);
      if (!mounted) return;
      setState(() {
        _profileMetrics = metrics;
        _isLoadingProfileMetrics = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingProfileMetrics = false);
      _showSnackBar(appErrorMessage(error), success: false);
    }
  }

  Future<void> _loadMonitorEntries() async {
    setState(() => _isLoadingMonitorEntries = true);
    try {
      final entries = await ref.refresh(apiMonitorEntriesProvider.future);
      if (!mounted) return;
      setState(() {
        _monitorEntries = entries;
        _isLoadingMonitorEntries = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingMonitorEntries = false);
      _showSnackBar(appErrorMessage(error), success: false);
    }
  }

  Future<void> _loadAdminDashboard() async {
    setState(() => _isLoadingAdminDashboard = true);
    try {
      final metrics = await _buildAdminDashboardMetrics();
      if (!mounted) return;
      setState(() {
        _adminDashboardMetrics = metrics;
        _isLoadingAdminDashboard = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingAdminDashboard = false);
      _showSnackBar(appErrorMessage(error), success: false);
    }
  }

  void _syncSelectedRestaurantDraft() {
    final restaurant = _selectedRestaurant;
    if (restaurant == null) {
      _isSponsored = false;
      _selectedSponsorshipTier = 'silver';
      _sponsorshipLabelController.clear();
      return;
    }
    _isSponsored = restaurant.isSponsored;
    _selectedSponsorshipTier = restaurant.sponsorshipTier;
    _sponsorshipLabelController.text = restaurant.sponsorshipLabel;
  }

  RestaurantSubmission? _findSubmissionByTimestamp(
    List<RestaurantSubmission> submissions,
    DateTime createdAt,
  ) {
    for (final submission in submissions) {
      if (submission.createdAt == createdAt) return submission;
    }
    return null;
  }

  Restaurant? _findRestaurantById(List<Restaurant> restaurants, String id) {
    for (final restaurant in restaurants) {
      if (restaurant.id == id) return restaurant;
    }
    return null;
  }

  Future<void> _submitSponsorshipUpdate() async {
    final restaurant = _selectedRestaurant;
    if (restaurant == null) {
      _showSnackBar('Əvvəlcə restoran seçin.', success: false);
      return;
    }
    try {
      await ref.read(adminPanelActionsProvider.notifier).updateSponsorship(
            restaurant: restaurant,
            isSponsored: _isSponsored,
            tier: _selectedSponsorshipTier,
            label: _sponsorshipLabelController.text.trim(),
          );
      await _loadRestaurants();
      if (!mounted) return;
      _showSnackBar('Monetizasiya yeniləndi.');
    } on AppException catch (error) {
      if (!mounted) return;
      _showSnackBar(error.message, success: false);
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(appErrorMessage(error), success: false);
    }
  }

  Future<_AdminDashboardMetrics> _buildAdminDashboardMetrics() async {
    final analytics = await ref.read(analyticsStoreProvider).load();
    final restaurants = _restaurants.isNotEmpty
        ? _restaurants
        : await ref.read(restaurantRepositoryProvider).fetchAll();
    if (restaurants.isEmpty) {
      return const _AdminDashboardMetrics();
    }

    final restaurantById = {
      for (final restaurant in restaurants) restaurant.id: restaurant,
    };
    final viewCounts = <String, int>{};
    final reservationCounts = <String, int>{};
    final now = DateTime.now();
    final weekDays = List<DateTime>.generate(
      7,
      (index) => DateTime(now.year, now.month, now.day).subtract(
        Duration(days: 6 - index),
      ),
    );
    final weeklyViews = List<int>.filled(7, 0);
    final weeklyReservations = List<int>.filled(7, 0);

    for (final event in analytics) {
      final restaurantId = _extractDetailValue(event.detail, 'restaurant');
      if (restaurantId == null || !restaurantById.containsKey(restaurantId)) {
        continue;
      }
      switch (event.type) {
        case 'view':
          viewCounts.update(restaurantId, (value) => value + 1, ifAbsent: () => 1);
          final eventDay = DateTime(
            event.createdAt.year,
            event.createdAt.month,
            event.createdAt.day,
          );
          for (var i = 0; i < weekDays.length; i++) {
            if (_isSameDay(eventDay, weekDays[i])) {
              weeklyViews[i] += 1;
              break;
            }
          }
          break;
        case 'reservation':
          reservationCounts.update(
            restaurantId,
            (value) => value + 1,
            ifAbsent: () => 1,
          );
          final eventDay = DateTime(
            event.createdAt.year,
            event.createdAt.month,
            event.createdAt.day,
          );
          for (var i = 0; i < weekDays.length; i++) {
            if (_isSameDay(eventDay, weekDays[i])) {
              weeklyReservations[i] += 1;
              break;
            }
          }
          break;
      }
    }

    _RestaurantDashboardItem? mostViewed;
    if (viewCounts.isNotEmpty) {
      final top = viewCounts.entries.reduce((a, b) => a.value >= b.value ? a : b);
      mostViewed = _RestaurantDashboardItem(
        restaurant: restaurantById[top.key]!,
        value: top.value,
      );
    }

    _RestaurantDashboardItem? mostReserved;
    if (reservationCounts.isNotEmpty) {
      final top = reservationCounts.entries.reduce((a, b) => a.value >= b.value ? a : b);
      mostReserved = _RestaurantDashboardItem(
        restaurant: restaurantById[top.key]!,
        value: top.value,
      );
    }

    _RestaurantDashboardItem? topRated;
    Restaurant? bestRated;
    for (final restaurant in restaurants) {
      if (restaurant.reviewCount <= 0) continue;
      if (bestRated == null) {
        bestRated = restaurant;
        continue;
      }
      final ratingCompare = restaurant.averageRating.compareTo(
        bestRated.averageRating,
      );
      if (ratingCompare > 0 ||
          (ratingCompare == 0 &&
              restaurant.reviewCount > bestRated.reviewCount)) {
        bestRated = restaurant;
      }
    }
    if (bestRated != null) {
      final restaurant = bestRated;
      topRated = _RestaurantDashboardItem(
        restaurant: restaurant,
        value: restaurant.averageRating.round(),
        subtitle:
            '${restaurant.averageRating.toStringAsFixed(1)} • ${restaurant.reviewCount} review',
      );
    }

    final totalViews = viewCounts.values.fold<int>(0, (sum, value) => sum + value);
    final totalReservations = reservationCounts.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    final activeRestaurants = restaurants.where((restaurant) => restaurant.isActive).length;
    final ratedRestaurants = restaurants.where((restaurant) => restaurant.reviewCount > 0);
    final averageRating = ratedRestaurants.isEmpty
        ? 0.0
        : ratedRestaurants
                .map((restaurant) => restaurant.averageRating)
                .reduce((a, b) => a + b) /
            ratedRestaurants.length;

    return _AdminDashboardMetrics(
      mostViewed: mostViewed,
      mostReserved: mostReserved,
      topRated: topRated,
      totalViews: totalViews,
      totalReservations: totalReservations,
      activeRestaurants: activeRestaurants,
      averageRating: averageRating,
      weeklyViews: weeklyViews,
      weeklyReservations: weeklyReservations,
    );
  }

  String? _extractDetailValue(String detail, String key) {
    final match = RegExp('$key:([^\\s]+)').firstMatch(detail);
    return match?.group(1);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Iterable<String> _filteredOptions(String input, List<String> options) {
    final query = input.trim().toLowerCase();
    if (query.isEmpty) return options;
    return options.where((option) => option.toLowerCase().contains(query));
  }

  void _showSnackBar(
    String message, {
    bool success = true,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
        action: actionLabel != null && onAction != null
            ? SnackBarAction(
                label: actionLabel,
                onPressed: onAction,
                textColor: Colors.white,
              )
            : null,
      ),
    );
  }

  void _applyCityDistrictSelection(String selection) {
    final separatorIndex = selection.indexOf(_cityDistrictSeparator);
    if (separatorIndex == -1) return;
    final city = selection.substring(0, separatorIndex).trim();
    final district = selection
        .substring(separatorIndex + _cityDistrictSeparator.length)
        .trim();
    setState(() {
      _cityController.text = city;
      _districtController.text = district;
    });
  }

  void _handleDistrictInputChange() {
    if (!mounted) return;
    setState(() {});
  }

  String? _validateZipCode(String? value, AppLocalizations loc) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return _zipCodeRegExp.hasMatch(trimmed)
        ? null
        : loc.translate('zipCodeInvalid');
  }

  Widget _buildDistrictSuggestionChips(
    BuildContext context,
    AppLocalizations loc,
  ) {
    final suggestions = _filteredOptions(
      _districtController.text,
      _districtOptions,
    ).take(_districtChipLimit).toList();
    if (suggestions.isEmpty) {
      return Text(
        loc.translate('districtChipsEmpty'),
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          loc.translate('districtChipHint'),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
        ),
        const SizedBox(height: AppSpacing.small),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: suggestions
              .map(
                (option) => ActionChip(
                  label: Text(option),
                  onPressed: () {
                    setState(() => _districtController.text = option);
                    _districtFocusNode.unfocus();
                  },
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;

    final submission = RestaurantSubmission(
      restaurant: _restaurantController.text.trim(),
      city: _cityController.text.trim(),
      category: _categoryController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      address: _addressController.text.trim(),
      openingTime: '09:00',
      closingTime: '23:00',
      qrMenuUrl: '',
      latitude: double.tryParse(
        _latitudeController.text.trim().replaceAll(',', '.'),
      ),
      longitude: double.tryParse(
        _longitudeController.text.trim().replaceAll(',', '.'),
      ),
      createdAt: DateTime.now(),
    );

    try {
      final message = await ref
          .read(adminPanelActionsProvider.notifier)
          .submitRestaurantSubmission(submission);
      _showSnackBar(
        message ?? 'Məlumat göndərildi. Biz sizinlə əlaqə saxlayacağıq.',
      );
    } on AppException catch (error) {
      _showSnackBar(error.message, success: false);
    } catch (error) {
      _showSnackBar(appErrorMessage(error), success: false);
    } finally {
      await _loadSubmissions();
    }

    _restaurantController.clear();
    _cityController.clear();
    _districtController.clear();
    _categoryController.clear();
    _phoneController.clear();
    _emailController.clear();
    _addressController.clear();
    _zipCodeController.clear();
    _latitudeController.clear();
    _longitudeController.clear();
  }

  void _addMenuItemPreview() {
    if (_menuNameController.text.isEmpty || _menuPriceController.text.isEmpty) {
      return;
    }
    final price = double.tryParse(
      _menuPriceController.text.replaceAll(',', '.'),
    );
    if (price == null) {
      return;
    }
    setState(() {
      _draftMenu.add(
        MenuItem(
          name: _menuNameController.text.trim(),
          description: _menuDescriptionController.text.trim(),
          price: price,
        ),
      );
      _menuNameController.clear();
      _menuDescriptionController.clear();
      _menuPriceController.clear();
    });
  }

  void _addImagePreview() {
    final url = _imageUrlController.text.trim();
    if (url.isEmpty) return;
    if (!_isValidImageUrl(url)) {
      _showSnackBar(
        'Keçərli https:// və ya http:// URL daxil edin.',
        success: false,
      );
      return;
    }
    if (_draftImages.contains(url)) {
      _showSnackBar('Bu URL artıq siyahıda var.', success: false);
      return;
    }
    setState(() {
      _draftImages.add(url);
      _imageUrlController.clear();
    });
  }

  bool _isValidImageUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  }

  Future<void> _submitMenuUpdate() async {
    if (_selectedRestaurant == null) {
      _showSnackBar('Restoran seçin.', success: false);
      return;
    }
    if (_draftMenu.isEmpty) {
      _showSnackBar('Əvvəlcə menyuya əlavə edin.', success: false);
      return;
    }
    try {
      final message = await ref.read(adminPanelActionsProvider.notifier).updateMenu(
            restaurantId: _selectedRestaurant!.id,
            menu: List.from(_draftMenu),
          );
      _showSnackBar(message ?? 'Menyu uğurla yeniləndi.');
      setState(() => _draftMenu.clear());
    } on AppException catch (error) {
      _showSnackBar(error.message, success: false);
    } catch (error) {
      _showSnackBar(appErrorMessage(error), success: false);
    } finally {
      await _loadRestaurants();
    }
  }

  Future<void> _submitImagesUpdate() async {
    if (_selectedRestaurant == null) {
      _showSnackBar('Restoran seçin.', success: false);
      return;
    }
    if (_draftImages.isEmpty) {
      _showSnackBar('Yeni şəkil əlavə edin.', success: false);
      return;
    }
    try {
      final message = await ref
          .read(adminPanelActionsProvider.notifier)
          .updateImages(
            restaurantId: _selectedRestaurant!.id,
            images: List.from(_draftImages),
          );
      _showSnackBar(
        message ?? 'Şəkillər yeniləndi — siyahını yenilə.',
        actionLabel: 'Yenilə',
        onAction: () => _loadRestaurants(),
      );
      setState(() => _draftImages.clear());
    } on AppException catch (error) {
      _showSnackBar(error.message, success: false);
    } catch (error) {
      _showSnackBar(appErrorMessage(error), success: false);
    } finally {
      await _loadRestaurants();
    }
  }

  Future<void> _submitPriceUpdate() async {
    if (_selectedRestaurant == null) {
      _showSnackBar('Restoran seçin.', success: false);
      return;
    }
    if (_priceRangeController.text.isEmpty) {
      _showSnackBar('Qiymət aralığını daxil edin.', success: false);
      return;
    }
    try {
      final message = await ref
          .read(adminPanelActionsProvider.notifier)
          .updatePriceRange(
            restaurantId: _selectedRestaurant!.id,
            priceRange: _priceRangeController.text.trim(),
          );
      _showSnackBar(message ?? 'Qiymət aralığı yeniləndi.');
    } on AppException catch (error) {
      _showSnackBar(error.message, success: false);
    } catch (error) {
      _showSnackBar(appErrorMessage(error), success: false);
    } finally {
      await _loadRestaurants();
    }
  }

  Future<void> _submitAvailabilityUpdate() async {
    if (_selectedRestaurant == null) {
      _showSnackBar('Restoran seçin.', success: false);
      return;
    }
    final availability = _parseAvailability(_availabilityController.text);
    if (availability.isEmpty) {
      _showSnackBar('Məsələn: 18:00:true,19:00:false', success: false);
      return;
    }
    try {
      final message = await ref
          .read(adminPanelActionsProvider.notifier)
          .updateAvailability(
            restaurantId: _selectedRestaurant!.id,
            availability: availability,
          );
      _showSnackBar(message ?? 'Boş masa saatları yeniləndi.');
    } on AppException catch (error) {
      _showSnackBar(error.message, success: false);
    } catch (error) {
      _showSnackBar(appErrorMessage(error), success: false);
    } finally {
      await _loadRestaurants();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final locale = ref.watch(localeControllerProvider);
    final runningActions = ref.watch(adminActionStatusProvider);
    final isSendingSponsorship = runningActions.contains('sponsorship');
    final isSendingPrice = runningActions.contains('price');
    final isSendingAvailability = runningActions.contains('availability');
    final adminTheme = Theme.of(context).copyWith(
      scaffoldBackgroundColor: _panelMutedColor,
      textTheme: Theme.of(context).textTheme.apply(
        bodyColor: const Color(0xFFF7EBCB),
        displayColor: const Color(0xFFF7EBCB),
      ),
      appBarTheme: Theme.of(context).appBarTheme.copyWith(
        backgroundColor: _panelMutedColor,
        foregroundColor: const Color(0xFFF7EBCB),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF171513),
        labelStyle: const TextStyle(
          color: _panelTextColor,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: const TextStyle(color: Color(0xFFBBAE8A)),
        floatingLabelStyle: const TextStyle(
          color: AppDesignSystem.primary,
          fontWeight: FontWeight.w700,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF5E4B29)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppDesignSystem.primary, width: 1.4),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF5E4B29)),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        textColor: Color(0xFFF7EBCB),
        iconColor: AppDesignSystem.primary,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFF7EBCB),
          side: const BorderSide(color: Color(0xFF5E4B29)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppDesignSystem.primary,
          foregroundColor: const Color(0xFF151515),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFFE0B84F),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: const Color(0xFF171513),
        textStyle: const TextStyle(
          color: Color(0xFFF7EBCB),
          fontWeight: FontWeight.w600,
        ),
      ),
      iconTheme: const IconThemeData(color: AppDesignSystem.primary),
    );

    return Scaffold(
      backgroundColor: _panelMutedColor,
      appBar: AppBar(
        leading: _HamburgerLanguageSelector(
          locale: locale,
          loc: loc,
          onSelected: (value) {
            ref.read(localeControllerProvider.notifier).setLocale(value);
          },
        ),
        title: Text(loc.translate('drawerAdmin')),
      ),
      body: Theme(
        data: adminTheme,
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Color(0xFFF7EBCB)),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Restoran sahibi məlumatı əlavə edin',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.medium),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _restaurantController,
                        decoration: const InputDecoration(labelText: 'Restoran adı'),
                        validator: (value) => value?.trim().isEmpty == true
                            ? 'Restoran adı tələb olunur'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.small),
                      TextFormField(
                        controller: _cityController,
                        decoration: const InputDecoration(labelText: 'Şəhər'),
                        validator: (value) => value?.trim().isEmpty == true
                            ? 'Şəhər tələb olunur'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.small),
                      TextFormField(
                        controller: _districtController,
                        decoration: const InputDecoration(labelText: 'Rayon'),
                      ),
                      const SizedBox(height: AppSpacing.small),
                      _buildDistrictSuggestionChips(context, loc),
                      const SizedBox(height: AppSpacing.small),
                      TextFormField(
                        controller: _categoryController,
                        decoration: const InputDecoration(labelText: 'Kateqoriya'),
                        validator: (value) => value?.trim().isEmpty == true
                            ? 'Kateqoriya tələb olunur'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.small),
                      TextFormField(
                        controller: _addressController,
                        decoration: const InputDecoration(labelText: 'Ünvan'),
                      ),
                      const SizedBox(height: AppSpacing.small),
                      TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(labelText: 'Telefon (istəyə bağlı)'),
                        keyboardType: TextInputType.phone,
                        inputFormatters: [PhoneInputFormatter()],
                      ),
                      const SizedBox(height: AppSpacing.small),
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(labelText: 'Email (istəyə bağlı)'),
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          final trimmed = value?.trim();
                          if (trimmed == null || trimmed.isEmpty) return null;
                          return _emailRegExp.hasMatch(trimmed)
                              ? null
                              : 'Etibarlı email daxil edin';
                        },
                      ),
                      const SizedBox(height: AppSpacing.medium),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submit,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text('Göndər'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.large),
                if (_isLoadingProfileMetrics)
                  const Center(child: CircularProgressIndicator())
                else if (_profileMetrics != null)
                  _buildProfileAnalytics(_profileMetrics!),
                const SizedBox(height: AppSpacing.large),
                if (_isLoadingAdminDashboard)
                  const Center(child: CircularProgressIndicator())
                else if (_adminDashboardMetrics != null)
                  _buildRestaurantPerformance(_adminDashboardMetrics!),
                const SizedBox(height: AppSpacing.large),
                if (_isLoadingMonitorEntries)
                  const Center(child: CircularProgressIndicator())
                else if (_monitorEntries.isNotEmpty)
                  _buildMonitorSection(_monitorEntries),
                const Divider(),
                const SizedBox(height: AppSpacing.medium),
                const Text(
                  'Restoran yeniləmələri',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.medium),
                if (_isLoadingRestaurants)
                  const Center(child: CircularProgressIndicator())
                else if (_restaurants.isEmpty)
                  const Text('Restoran yoxdur.')
                else
                  DropdownButtonFormField<Restaurant>(
                    initialValue: _selectedRestaurant,
                    items: _restaurants
                        .map(
                          (restaurant) => DropdownMenuItem<Restaurant>(
                            value: restaurant,
                            child: Text(restaurant.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedRestaurant = value;
                        _syncSelectedRestaurantDraft();
                      });
                    },
                    decoration: const InputDecoration(labelText: 'Restoran seçin'),
                  ),
                const SizedBox(height: AppSpacing.large),
                _panel(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Monetization & sponsorship',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile.adaptive(
                          value: _isSponsored,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Sponsored placement'),
                          subtitle: const Text(
                            'Featured restaurants are promoted on cards and home sections.',
                            style: TextStyle(color: _panelTextColor),
                          ),
                          onChanged: _selectedRestaurant == null
                              ? null
                              : (value) => setState(() => _isSponsored = value),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment<String>(value: 'silver', label: Text('Silver')),
                            ButtonSegment<String>(value: 'gold', label: Text('Gold')),
                          ],
                          selected: {_selectedSponsorshipTier},
                          onSelectionChanged: _selectedRestaurant == null
                              ? null
                              : (selection) {
                                  setState(() {
                                    _selectedSponsorshipTier = selection.first;
                                  });
                                },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _sponsorshipLabelController,
                          decoration: const InputDecoration(
                            labelText: 'Sponsor label',
                            hintText: 'Featured tonight',
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: isSendingSponsorship ? null : _submitSponsorshipUpdate,
                            icon: const Icon(Icons.workspace_premium_outlined),
                            label: isSendingSponsorship
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text('Apply sponsorship'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.large),
                _buildMenuManagementCard(context),
                const SizedBox(height: AppSpacing.medium),
                const Text('Qiymət aralığı'),
                const SizedBox(height: AppSpacing.small),
                TextField(
                  controller: _priceRangeController,
                  decoration: const InputDecoration(hintText: 'Məsələn: 25-50 AZN'),
                ),
                const SizedBox(height: AppSpacing.small),
                ElevatedButton(
                  onPressed: isSendingPrice ? null : _submitPriceUpdate,
                  child: isSendingPrice
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Qiyməti yenilə'),
                ),
                const SizedBox(height: AppSpacing.medium),
                const Text('Boş masa saatları'),
                const SizedBox(height: AppSpacing.small),
                TextField(
                  controller: _availabilityController,
                  decoration: const InputDecoration(hintText: '18:00:true,19:00:false'),
                ),
                const SizedBox(height: AppSpacing.small),
                ElevatedButton(
                  onPressed: isSendingAvailability ? null : _submitAvailabilityUpdate,
                  child: isSendingAvailability
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Boş saatları yenilə'),
                ),
                const SizedBox(height: AppSpacing.large),
                const Divider(),
                const SizedBox(height: AppSpacing.medium),
                const Text(
                  'Son göndərişlər',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.small),
                if (_isLoadingSubmissions)
                  const Center(child: CircularProgressIndicator())
                else if (_submissions.isEmpty)
                  const Text('Hələ göndəriş yoxdur.')
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _submissions.length,
                    separatorBuilder: (context, index) => const Divider(),
                    itemBuilder: (context, index) {
                      final submission = _submissions[index];
                      final contact = submission.phone.isNotEmpty
                          ? submission.phone
                          : submission.email;
                      return ListTile(
                        title: Text(submission.restaurant),
                        subtitle: Text('${submission.city} • ${submission.category}'),
                        trailing: Text(contact.isNotEmpty ? contact : 'Əlaqə yoxdur'),
                        selected: _highlightedSubmission == submission,
                        selectedTileColor: Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.08),
                        onTap: () {
                          setState(() {
                            _highlightedSubmission = submission;
                          });
                        },
                      );
                    },
                  ),
                const SizedBox(height: AppSpacing.small),
                _buildSubmissionActionPanel(),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Widget _buildSubmissionActionPanel() {
    if (_highlightedSubmission == null) {
      return const SizedBox();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
      child: Wrap(
        spacing: AppSpacing.small,
        runSpacing: AppSpacing.small,
        children: [
          SizedBox(
            width: 220,
            child: ElevatedButton(
              onPressed: () =>
                  _showSnackBar('Qəbul əməliyyatı hələ tamamlanmayıb.'),
              child: const Text('Qəbul et'),
            ),
          ),
          SizedBox(
            width: 220,
            child: OutlinedButton(
              onPressed: () => _showSnackBar(
                'Rədd əməliyyatı hələ dəstəklənmir.',
                success: false,
              ),
              child: const Text('Rədd et'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuManagementCard(BuildContext context) {
    final restaurant = _selectedRestaurant;
    final textTheme = Theme.of(context).textTheme;
    final runningActions = ref.watch(adminActionStatusProvider);
    final isSendingMenu = runningActions.contains('menu');
    final isSendingImages = runningActions.contains('images');
    return _panel(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Menyu meneceri',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            if (restaurant == null)
              const Text('Restoran seçin ki, menyunu redaktə edə biləsiniz.')
            else ...[
              if (_isLoadingProfileMetrics)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_profileMetrics != null) ...[
                _buildProfileAnalytics(_profileMetrics!),
                const SizedBox(height: AppSpacing.medium),
              ],
              if (_isLoadingAdminDashboard)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_adminDashboardMetrics != null) ...[
                _buildRestaurantPerformance(_adminDashboardMetrics!),
                const SizedBox(height: AppSpacing.medium),
              ],
              if (_isLoadingMonitorEntries)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_monitorEntries.isNotEmpty) ...[
                _buildMonitorSection(_monitorEntries),
                const SizedBox(height: AppSpacing.medium),
              ],
              Text(
                'Hazırkı menyu (${restaurant.menu.length})',
                style: textTheme.titleMedium?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.small),
              restaurant.menu.isEmpty
                  ? const Text('Restoranın menyusu hələ boşdur.')
                  : Column(
                      children: restaurant.menu
                          .map((item) => _buildMenuLine(context, item))
                          .toList(),
                    ),
              const SizedBox(height: AppSpacing.medium),
            ],
            const SizedBox(height: AppSpacing.small),
            const Text(
              'Hazırkı şəkillər',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            if (restaurant == null || restaurant.images.isEmpty)
              const Text('Şəkillər hələ yoxdur.')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: restaurant.images.map(_buildRestaurantImage).toList(),
              ),
            const SizedBox(height: AppSpacing.medium),
            const Text(
              'Yeni yemək əlavə et',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _menuNameController,
                    decoration: const InputDecoration(labelText: 'Yemək adı'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _menuPriceController,
                    decoration: const InputDecoration(
                      labelText: 'Qiymət (AZN)',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ),
              ],
            ),
            TextField(
              controller: _menuDescriptionController,
              decoration: const InputDecoration(
                labelText: 'Yemək təsviri (istəyə bağlı)',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: AppSpacing.medium),
            Text(
              'Planlaşdırılmış yeməklər (${_draftMenu.length})',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.small),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _draftMenu.isEmpty
                  ? [
                      Chip(
                        label: Text(
                          'Yeni yemək daxil edin',
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    ]
                  : _draftMenu
                        .map(
                          (menuItem) => InputChip(
                            label: Text(
                              '${menuItem.name} (${menuItem.price.toStringAsFixed(1)} ₼)',
                            ),
                            onDeleted: () {
                              setState(() {
                                _draftMenu.remove(menuItem);
                              });
                            },
                          ),
                        )
                        .toList(),
            ),
            if (_draftMenu.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(() => _draftMenu.clear()),
                  child: const Text('Preview təmizlə'),
                ),
              ),
            const SizedBox(height: AppSpacing.small),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                ElevatedButton(
                  onPressed: _addMenuItemPreview,
                  child: const Text('Menyuya əlavə et'),
                ),
                ElevatedButton(
                  onPressed: isSendingMenu ? null : _submitMenuUpdate,
                  child: isSendingMenu
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Serverə göndər'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.medium),
            const Text(
              'Yeni şəkil əlavə et',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 220, maxWidth: 420),
                  child: TextField(
                      controller: _imageUrlController,
                      decoration: const InputDecoration(
                        labelText: 'Şəkil URL',
                        hintText: 'https://',
                      ),
                  ),
                ),
                ElevatedButton(
                  onPressed: _addImagePreview,
                  child: const Text('Preview əlavə et'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.medium),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _draftImages.isEmpty
                  ? [
                      Chip(
                        label: Text(
                          'Şəkil URL daxil edin',
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    ]
                  : _draftImages
                        .map(
                          (imageUrl) => InputChip(
                            label: Text(imageUrl),
                            onDeleted: () {
                              setState(() => _draftImages.remove(imageUrl));
                            },
                          ),
                        )
                        .toList(),
            ),
            const SizedBox(height: AppSpacing.small),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: isSendingImages ? null : _submitImagesUpdate,
                child: isSendingImages
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Şəkilləri serverə göndər'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileAnalytics(ProfileMetrics metrics) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              loc.translate('profileStatsTitle'),
              style: textTheme.titleLarge,
            ),
            const Spacer(),
            IconButton(
              onPressed: _loadProfileMetrics,
              icon: const Icon(Icons.refresh),
              tooltip: loc.translate('refreshLabel'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.small),
        Wrap(
          spacing: AppSpacing.small,
          runSpacing: AppSpacing.small,
          children: [
            _analyticsStatCard(
              context: context,
              label: loc.translate('favoritesStat'),
              value: '${metrics.favoriteCount}',
              icon: Icons.favorite,
              color: Colors.redAccent,
            ),
            _analyticsStatCard(
              context: context,
              label: loc.translate('reservationsStat'),
              value: '${metrics.reservationCount}',
              icon: Icons.event_available,
              color: AppDesignSystem.primary,
            ),
            _analyticsStatCard(
              context: context,
              label: loc.translate('reviewsStat'),
              value: '${metrics.reviewCount}',
              icon: Icons.rate_review,
              color: Colors.orangeAccent,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.medium),
        _panel(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      loc.translate('averageRating'),
                      style: textTheme.titleMedium?.copyWith(color: Colors.white),
                    ),
                    const Spacer(),
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.amber[700],
                      child: Text(
                        metrics.reviewCount == 0
                            ? '0.0'
                            : metrics.averageRating.toStringAsFixed(1),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  metrics.reviewCount == 0
                      ? loc.translate('noReviewsYet')
                      : loc.translate('recentReviewsTitle'),
                  style: textTheme.bodyMedium?.copyWith(color: _panelTextColor),
                ),
                const SizedBox(height: AppSpacing.small),
                if (metrics.recentReviews.isEmpty)
                  Text(loc.translate('noReviewsYet'))
                else
                  Column(
                    children: metrics.recentReviews.map((event) {
                      final rating = ProfileAnalytics.parseRatingDetail(
                        event.detail,
                      );
                      final formattedDate = event.createdAt
                          .toLocal()
                          .toString()
                          .split('.')
                          .first;
                      final ratingText = rating == null
                          ? '?'
                          : rating.toStringAsFixed(1);
                      return ListTile(
                        leading: const Icon(
                          Icons.star,
                          color: Colors.amber,
                          size: 20,
                        ),
                        title: Text('Rating $ratingText'),
                        subtitle: Text(formattedDate),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        _buildRecentReservations(loc, textTheme, metrics),
        const SizedBox(height: AppSpacing.medium),
        _buildFavoriteActivity(loc, textTheme, metrics),
      ],
    );
  }

  Widget _buildRecentReservations(
    AppLocalizations loc,
    TextTheme textTheme,
    ProfileMetrics metrics,
  ) {
    if (metrics.recentReservations.isEmpty) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          loc.translate('recentReservationsTitle'),
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.small),
        Column(
          children: metrics.recentReservations.map((event) {
            final restaurantName =
                ProfileAnalytics.parseRestaurantName(event.detail) ?? '—';
            final schedule = ProfileAnalytics.parseReservationScheduled(
              event.detail,
            );
            final subtitle = schedule != null
                ? ProfileAnalytics.formatDateTime(schedule)
                : event.detail;
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.event_available,
                color: AppDesignSystem.primary,
                size: 20,
              ),
              title: Text(restaurantName),
              subtitle: Text(subtitle),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildFavoriteActivity(
    AppLocalizations loc,
    TextTheme textTheme,
    ProfileMetrics metrics,
  ) {
    if (metrics.recentFavorites.isEmpty) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          loc.translate('recentFavoritesTitle'),
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.small),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: metrics.recentFavorites.map((event) {
            final name =
                ProfileAnalytics.parseRestaurantName(event.detail) ?? '—';
            final action = ProfileAnalytics.parseFavoriteAction(event.detail);
            final labelKey = action == 'removed'
                ? 'favoriteActionRemoved'
                : 'favoriteActionAdded';
            final label = loc.translate(labelKey, args: {'name': name});
            return Chip(label: Text(label));
          }).toList(),
        ),
      ],
    );
  }

  Widget _analyticsStatCard({
    required BuildContext context,
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return SizedBox(
      width: 160,
      child: _panel(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: color.withValues(alpha: color.a * 0.2),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(height: 12),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _panelTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _panel({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _panelBorderColor),
        boxShadow: const [
          BoxShadow(
            color: AppDesignSystem.shadowSubtle,
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }

  Widget _buildRestaurantPerformance(_AdminDashboardMetrics metrics) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth < 720;
    final summaryWidth = compact ? ((screenWidth - 48) / 2).clamp(150.0, 320.0) : 170.0;
    final performanceWidth = compact ? screenWidth - 32 : 240.0;
    final cards = [
      if (metrics.mostViewed != null)
        _performanceCard(
          title: 'Ən çox baxılan',
          item: metrics.mostViewed!,
          icon: Icons.visibility_outlined,
          color: Colors.indigo,
          valueLabel: '${metrics.mostViewed!.value} baxış',
        ),
      if (metrics.mostReserved != null)
        _performanceCard(
          title: 'Ən çox rezervasiya',
          item: metrics.mostReserved!,
          icon: Icons.event_seat_outlined,
          color: Colors.teal,
          valueLabel: '${metrics.mostReserved!.value} rezervasiya',
        ),
      if (metrics.topRated != null)
        _performanceCard(
          title: 'Ən yüksək reytinq',
          item: metrics.topRated!,
          icon: Icons.workspace_premium_outlined,
          color: Colors.amber[800]!,
          valueLabel: metrics.topRated!.subtitle ?? '${metrics.topRated!.value}',
        ),
    ];

    if (cards.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF231A12), Color(0xFF15120F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF5E4B29)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x3315100B),
                blurRadius: 24,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.insights_rounded,
                  color: AppDesignSystem.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Statistik dashboard',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Platform performansını, rezervasiya trendini və ən güclü restoranları bir baxışda göstərir.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: _panelTextColor,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _loadAdminDashboard,
                icon: const Icon(Icons.refresh),
                tooltip: 'Yenilə',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Wrap(
          spacing: AppSpacing.small,
          runSpacing: AppSpacing.small,
          children: [
            _adminSummaryChip(
              icon: Icons.visibility_outlined,
              label: 'Ümumi baxış',
              value: '${metrics.totalViews}',
              width: summaryWidth,
            ),
            _adminSummaryChip(
              icon: Icons.event_available_outlined,
              label: 'Ümumi rezervasiya',
              value: '${metrics.totalReservations}',
              width: summaryWidth,
            ),
            _adminSummaryChip(
              icon: Icons.storefront_outlined,
              label: 'Aktiv restoran',
              value: '${metrics.activeRestaurants}',
              width: summaryWidth,
            ),
            _adminSummaryChip(
              icon: Icons.star_outline,
              label: 'Orta reytinq',
              value: metrics.averageRating == 0
                  ? '0.0'
                  : metrics.averageRating.toStringAsFixed(1),
              width: summaryWidth,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.medium),
        _panel(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Son 7 günlük trend',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Qızılı xətt baxışları, firuzəyi xətt rezervasiyaları göstərir.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _panelTextColor,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: const [
                    _DashboardLegendChip(
                      color: Color(0xFFE0B84F),
                      label: 'Baxışlar',
                    ),
                    _DashboardLegendChip(
                      color: Color(0xFF6DD3CE),
                      label: 'Rezervasiyalar',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 14, 14, 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF17130F),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                  ),
                  child: SizedBox(
                    height: compact ? 200 : 220,
                    child: _buildAdminDashboardChart(metrics),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        Wrap(
          spacing: AppSpacing.small,
          runSpacing: AppSpacing.small,
          children: cards
              .map((card) => SizedBox(width: performanceWidth, child: card))
              .toList(),
        ),
      ],
    );
  }

  Widget _adminSummaryChip({
    required IconData icon,
    required String label,
    required String value,
    required double width,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1F1914), Color(0xFF17130F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF5E4B29)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22110D09),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppDesignSystem.primary.withValues(alpha: 0.14),
            child: Icon(icon, color: AppDesignSystem.primary, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: const TextStyle(color: _panelTextColor, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminDashboardChart(_AdminDashboardMetrics metrics) {
    final maxViews = metrics.weeklyViews.isEmpty ? 0 : metrics.weeklyViews.reduce(math.max);
    final maxReservations = metrics.weeklyReservations.isEmpty
        ? 0
        : metrics.weeklyReservations.reduce(math.max);
    final maxY = math.max(4, math.max(maxViews, maxReservations) + 2).toDouble();

    List<FlSpot> toSpots(List<int> values) {
      return values.asMap().entries
          .map((entry) => FlSpot(entry.key.toDouble(), entry.value.toDouble()))
          .toList();
    }

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: 6,
        minY: 0,
        maxY: maxY,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: Colors.white.withValues(alpha: 0.08),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: math.max(1, (maxY / 4).ceil()).toDouble(),
              getTitlesWidget: (value, meta) => Text(
                value.toInt().toString(),
                style: const TextStyle(color: _panelTextColor, fontSize: 11),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                const labels = ['B.e', 'Ç.a', 'Ç', 'C.a', 'C', 'Ş', 'B'];
                final index = value.toInt();
                if (index < 0 || index >= labels.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    labels[index],
                    style: const TextStyle(color: _panelTextColor, fontSize: 11),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => const Color(0xFF231A12),
          ),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: 0,
              color: Colors.white.withValues(alpha: 0.08),
              strokeWidth: 1,
            ),
          ],
        ),
        lineBarsData: [
          LineChartBarData(
            spots: toSpots(metrics.weeklyViews),
            isCurved: true,
            color: const Color(0xFFE0B84F),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xFFE0B84F).withValues(alpha: 0.12),
            ),
          ),
          LineChartBarData(
            spots: toSpots(metrics.weeklyReservations),
            isCurved: true,
            color: const Color(0xFF6DD3CE),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xFF6DD3CE).withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _performanceCard({
    required String title,
    required _RestaurantDashboardItem item,
    required IconData icon,
    required Color color,
    required String valueLabel,
  }) {
    return _panel(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.14),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              item.restaurant.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${item.restaurant.city} • ${item.restaurant.category}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: _panelTextColor),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                valueLabel,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonitorSection(Map<String, ApiMonitorEntry> entries) {
    final cards = _monitorLabels.entries
        .map((entry) {
          final stats = entries[entry.key];
          return stats == null
              ? null
              : _buildMonitorCard(entry.key, stats, entry.value);
        })
        .whereType<Widget>()
        .toList();
    if (cards.isEmpty) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'REST monitorinqi',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              onPressed: () {
                _loadMonitorEntries();
              },
              icon: const Icon(Icons.sync),
              tooltip: 'Yenilə',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.small),
        Wrap(
          spacing: AppSpacing.small,
          runSpacing: AppSpacing.small,
          children: cards,
        ),
        const SizedBox(height: AppSpacing.small),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  _loadRestaurants();
                },
                icon: const Icon(Icons.sync_alt),
                label: const Text('Sinxronizasiyanı təkrar et'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMonitorCard(String key, ApiMonitorEntry entry, String label) {
    final success = entry.success;
    final color = success ? Colors.green : Colors.redAccent;
    return SizedBox(
      width: 220,
      child: _panel(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    success ? Icons.check_circle : Icons.error_outline,
                    color: color,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                entry.message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: _panelTextColor),
              ),
              const SizedBox(height: 6),
              Text(
                _formatTimestamp(entry.updatedAt),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: _panelTextColor),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    _loadRestaurants();
                  },
                  child: const Text('Yenidən yoxla'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    return '${timestamp.toLocal()}'.split('.').first;
  }

  static const Map<String, String> _monitorLabels = {
    'fetchRestaurants': 'Restoran siyahisi',
    'fetchRecommendations': 'Tövsiyələr',
    'submitRestaurant': 'Restoran göndərişi',
    'updateMenu': 'Menyu yenilənməsi',
    'updatePriceRange': 'Qiymət aralığı',
    'updateAvailability': 'Boş masa saatları',
    'updateImages': 'Şəkil yenilənməsi',
    'submitReservation': 'Rezervasiya',
    'submitReview': 'Rəy göndərilməsi',
  };

  Widget _buildRestaurantImage(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 110,
        height: 70,
        color: Colors.grey[200],
        child: AppNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          memCacheWidth: 220,
          errorWidget: const Center(child: Icon(Icons.broken_image, size: 28)),
          placeholder: const ShimmerLoading(
            height: 70,
            width: 110,
            borderRadius: BorderRadius.zero,
          ),
        ),
      ),
    );
  }

  Widget _buildMenuLine(BuildContext context, MenuItem item) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: textTheme.bodyLarge),
                if (item.description.isNotEmpty)
                  Text(item.description, style: textTheme.bodySmall),
              ],
            ),
          ),
          Text(
            '${item.price.toStringAsFixed(1)} ₼',
            style: textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }

  Map<String, bool> _parseAvailability(String input) {
    final entries = <String, bool>{};
    for (final part in input.split(',')) {
      final trimmed = part.trim();
      if (trimmed.isEmpty) continue;
      final pieces = trimmed.split(':');
      if (pieces.length != 2) continue;
      final key = pieces[0].trim();
      final value = pieces[1].trim().toLowerCase();
      if (value == 'true' || value == '?') {
        entries[key] = true;
      } else if (value == 'false' || value == '?') {
        entries[key] = false;
      }
    }
    return entries;
  }
}

class PhoneInputFormatter extends TextInputFormatter {
  static const _blocks = [2, 3, 2, 2];

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final truncated = digits.length <= 9 ? digits : digits.substring(0, 9);
    final buffer = StringBuffer('+994');
    if (truncated.isNotEmpty) {
      buffer.write(' ');
      var offset = 0;
      var first = true;
      for (final block in _blocks) {
        if (offset >= truncated.length) break;
        if (!first) buffer.write(' ');
        final end = math.min(offset + block, truncated.length);
        buffer.write(truncated.substring(offset, end));
        offset = end;
        first = false;
      }
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _HamburgerLanguageSelector extends StatelessWidget {
  const _HamburgerLanguageSelector({
    required this.locale,
    required this.loc,
    required this.onSelected,
  });

  final Locale locale;
  final AppLocalizations loc;
  final ValueChanged<Locale>? onSelected;

  Widget _barLine() {
    return Container(
      width: 20,
      height: 2,
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFE0B84F),
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<Locale>(
      tooltip: loc.translate('languageLabel'),
      color: const Color(0xFF171513),
      iconColor: const Color(0xFFE0B84F),
      surfaceTintColor: const Color(0xFF171513),
      onSelected: onSelected,
      initialValue: locale,
      itemBuilder: (context) => AppLocalizations.supportedLocales
          .map(
            (available) => PopupMenuItem<Locale>(
              value: available,
              child: Row(
                children: [
                  if (available == locale) ...[
                    const Icon(
                      Icons.check,
                      size: 18,
                      color: Color(0xFFE0B84F),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      loc.translate(AppLocalizations.languageKey(available)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFF7EBCB),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: Tooltip(
        message: loc.translate(AppLocalizations.languageKey(locale)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [_barLine(), _barLine(), _barLine()],
        ),
      ),
    );
  }
}

