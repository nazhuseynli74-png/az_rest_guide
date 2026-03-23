import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../data/profile_analytics.dart';
import '../../../data/restaurant_submission_store.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/menu_item.dart';
import '../../../models/reservation_record.dart';
import '../../../models/review.dart';
import '../../../models/restaurant.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/app_exception.dart';

class OwnerDashboardPage extends ConsumerStatefulWidget {
  const OwnerDashboardPage({super.key, this.initialCity});

  final String? initialCity;

  @override
  ConsumerState<OwnerDashboardPage> createState() => _OwnerDashboardPageState();
}

class _OwnerDashboardPageState extends ConsumerState<OwnerDashboardPage> {
  final _ownerFormKey = GlobalKey<FormState>();
  final _cityController = TextEditingController();
  final _restaurantController = TextEditingController();
  final _categoryController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  final _menuNameController = TextEditingController();
  final _menuDescriptionController = TextEditingController();
  final _menuPriceController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _priceRangeController = TextEditingController();
  final _reviewReplyController = TextEditingController();

  List<Restaurant> _restaurants = [];
  List<RestaurantSubmission> _recentSubmissions = [];
  List<ReservationRecord> _recentReservations = [];
  List<Review> _selectedRestaurantReviews = [];
  Restaurant? _selectedRestaurant;
  ProfileMetrics? _metrics;
  String? _fcmToken;
  final List<MenuItem> _draftMenu = [];
  final List<String> _draftImages = [];
  final Map<String, bool> _draftAvailability = {
    '12:00': true,
    '14:00': true,
    '16:00': false,
    '18:00': true,
    '20:00': true,
    '22:00': false,
  };

  bool _isLoading = true;
  bool _isLoadingSelectedReviews = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialCity != null) {
      _cityController.text = widget.initialCity!;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadData();
    });
  }

  @override
  void dispose() {
    _cityController.dispose();
    _restaurantController.dispose();
    _categoryController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _menuNameController.dispose();
    _menuDescriptionController.dispose();
    _menuPriceController.dispose();
    _imageUrlController.dispose();
    _priceRangeController.dispose();
    _reviewReplyController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }
    try {
      ref.invalidate(ownerDashboardDataProvider);
      final data = await ref
          .read(ownerDashboardDataProvider.future)
          .timeout(const Duration(seconds: 6));
      final selectedRestaurantId = _selectedRestaurant?.id;
      Restaurant? selectedRestaurant;
      if (selectedRestaurantId != null) {
        for (final item in data.restaurants) {
          if (item.id == selectedRestaurantId) {
            selectedRestaurant = item;
            break;
          }
        }
      }
      selectedRestaurant ??=
          data.restaurants.isNotEmpty ? data.restaurants.first : null;
      if (!mounted) return;
      setState(() {
        _restaurants = data.restaurants;
        _recentSubmissions = data.recentSubmissions;
        _recentReservations = data.recentReservations;
        _metrics = data.metrics;
        _fcmToken = data.fcmToken;
        _applySelectedRestaurant(selectedRestaurant);
        _isLoading = false;
      });
      await _loadSelectedRestaurantReviews();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _restaurants = const [];
        _recentSubmissions = const [];
        _recentReservations = const [];
        _metrics ??= const ProfileMetrics(
          favoriteCount: 0,
          reservationCount: 0,
          reviewCount: 0,
          averageRating: 0,
          recentReviews: [],
          recentReservations: [],
          recentFavorites: [],
        );
        _selectedRestaurantReviews = const [];
        _isLoading = false;
      });
      _showMessage('Owner dashboard yuklenmedi: ${appErrorMessage(error)}', success: false);
    }
  }

  Future<void> _loadSelectedRestaurantReviews() async {
    final restaurant = _selectedRestaurant;
    if (restaurant == null) {
      if (!mounted) return;
      setState(() {
        _selectedRestaurantReviews = const [];
        _isLoadingSelectedReviews = false;
      });
      return;
    }
    if (mounted) {
      setState(() => _isLoadingSelectedReviews = true);
    }
    try {
      final reviews = await ref.read(getRestaurantReviewsUseCaseProvider).call(
            restaurantId: restaurant.id,
            limit: 50,
          );
      if (!mounted) return;
      setState(() {
        _selectedRestaurantReviews = reviews;
        _isLoadingSelectedReviews = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _selectedRestaurantReviews = restaurant.reviews;
        _isLoadingSelectedReviews = false;
      });
    }
  }

  Future<void> _updateReservationStatus(
    ReservationRecord reservation,
    String status,
  ) async {
    await ref
        .read(restaurantRepositoryProvider)
        .updateReservationStatus(reservation.id, status);
    await ref.read(notificationServiceProvider).showReservationStatusNotification(
      restaurantName: reservation.restaurantName,
      status: status,
    );
    if (!mounted) return;
    _showMessage('Rezervasiya statusu yenilendi: $status');
    await _loadData();
  }

  void _showMessage(String message, {bool success = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  void _applySelectedRestaurant(Restaurant? restaurant, {bool clearDrafts = false}) {
    _selectedRestaurant = restaurant;
    _selectedRestaurantReviews = const [];
    _priceRangeController.text = restaurant?.priceRange ?? '';
    _draftAvailability
      ..clear()
      ..addAll(
        restaurant?.availability.isNotEmpty == true
            ? restaurant!.availability
            : {
                '12:00': true,
                '14:00': true,
                '16:00': false,
                '18:00': true,
                '20:00': true,
                '22:00': false,
              },
      );
    if (clearDrafts) {
      _draftMenu.clear();
      _draftImages.clear();
      _menuNameController.clear();
      _menuDescriptionController.clear();
      _menuPriceController.clear();
      _imageUrlController.clear();
    }
  }

  Future<void> _submitOwnerRestaurant() async {
    if (_ownerFormKey.currentState?.validate() != true) return;
    final submittedRestaurantName = _restaurantController.text.trim();
    final submittedCity = _cityController.text.trim();
    try {
      final submission = RestaurantSubmission(
        restaurant: submittedRestaurantName,
        city: submittedCity,
        category: _categoryController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        address: _addressController.text.trim(),
        openingTime: '09:00',
        closingTime: '23:00',
        qrMenuUrl: '',
        createdAt: DateTime.now(),
      );
      final message = await ref
          .read(ownerDashboardActionsProvider.notifier)
          .submitOwnerRestaurant(submission);
      if (!mounted) return;
      _showMessage(message ?? 'Restoran məlumatı göndərildi.');
      _restaurantController.clear();
      _categoryController.clear();
      _addressController.clear();
      _phoneController.clear();
      _emailController.clear();
      await _loadData();
      if (!mounted) return;
      final matchedRestaurant = _restaurants.cast<Restaurant?>().firstWhere(
        (restaurant) =>
            restaurant != null &&
            restaurant.name.trim().toLowerCase() ==
                submittedRestaurantName.toLowerCase() &&
            restaurant.city.trim().toLowerCase() == submittedCity.toLowerCase(),
        orElse: () => null,
      );
      if (matchedRestaurant != null) {
        setState(() {
          _applySelectedRestaurant(matchedRestaurant, clearDrafts: true);
        });
        DefaultTabController.maybeOf(context)?.animateTo(2);
      }
    } on AppException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, success: false);
    } catch (error) {
      if (!mounted) return;
      _showMessage(appErrorMessage(error), success: false);
    }
  }

  void _addDraftMenuItem() {
    if (_selectedRestaurant == null) {
      _showMessage('Əvvəlcə restoran seçin.', success: false);
      return;
    }
    final price = double.tryParse(_menuPriceController.text.trim().replaceAll(',', '.'));
    if (_menuNameController.text.trim().isEmpty || price == null) {
      _showMessage('Yemək adı və qiyməti düzgün daxil edin.', success: false);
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
    _showMessage('Yemək draft siyahısına əlavə olundu.');
  }

  void _addDraftImage() {
    final url = _imageUrlController.text.trim();
    if (_selectedRestaurant == null) {
      _showMessage('Əvvəlcə restoran seçin.', success: false);
      return;
    }
    final parsed = Uri.tryParse(url);
    final isValidUrl =
        parsed != null &&
        (parsed.scheme == 'http' || parsed.scheme == 'https') &&
        (parsed.host.isNotEmpty);
    if (url.isEmpty || !isValidUrl) {
      _showMessage('Düzgün şəkil URL daxil edin.', success: false);
      return;
    }
    if (_draftImages.contains(url)) {
      _showMessage('Bu şəkil artıq siyahıya əlavə olunub.', success: false);
      return;
    }
    setState(() {
      _draftImages.add(url);
      _imageUrlController.clear();
    });
    _showMessage('Şəkil draft siyahısına əlavə olundu.');
  }

  Future<void> _updateMenu() async {
    final restaurant = _selectedRestaurant;
    if (restaurant == null) {
      _showMessage('Əvvəlcə restoran seçin.', success: false);
      return;
    }
    if (_draftMenu.isEmpty) {
      _showMessage('Göndərmək üçün ən azı bir yemək əlavə edin.', success: false);
      return;
    }
    try {
      final nextMenu = [...restaurant.menu, ..._draftMenu];
      final message = await ref
          .read(ownerDashboardActionsProvider.notifier)
          .updateMenu(restaurantId: restaurant.id, menu: nextMenu);
      if (!mounted) return;
      _showMessage(message ?? 'Menyu yeniləndi.');
      setState(() => _draftMenu.clear());
      await _loadData();
    } on AppException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, success: false);
    } catch (error) {
      if (!mounted) return;
      _showMessage(appErrorMessage(error), success: false);
    }
  }

  Future<void> _updateImages() async {
    final restaurant = _selectedRestaurant;
    if (restaurant == null) {
      _showMessage('Əvvəlcə restoran seçin.', success: false);
      return;
    }
    if (_draftImages.isEmpty) {
      _showMessage('Göndərmək üçün ən azı bir şəkil URL əlavə edin.', success: false);
      return;
    }
    try {
      final nextImages = [...restaurant.images, ..._draftImages];
      final message = await ref
          .read(ownerDashboardActionsProvider.notifier)
          .updateImages(restaurantId: restaurant.id, images: nextImages);
      if (!mounted) return;
      _showMessage(message ?? 'Şəkillər yeniləndi.');
      setState(() => _draftImages.clear());
      await _loadData();
    } on AppException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, success: false);
    } catch (error) {
      if (!mounted) return;
      _showMessage(appErrorMessage(error), success: false);
    }
  }

  Future<void> _updatePriceRange() async {
    final restaurant = _selectedRestaurant;
    if (restaurant == null) {
      _showMessage('Əvvəlcə restoran seçin.', success: false);
      return;
    }
    if (_priceRangeController.text.trim().isEmpty) {
      _showMessage('Qiymət aralığını daxil edin.', success: false);
      return;
    }
    try {
      final message = await ref
          .read(ownerDashboardActionsProvider.notifier)
          .updatePriceRange(
            restaurantId: restaurant.id,
            priceRange: _priceRangeController.text.trim(),
          );
      if (!mounted) return;
      _showMessage(message ?? 'Qiymət aralığı yeniləndi.');
      await _loadData();
    } on AppException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, success: false);
    } catch (error) {
      if (!mounted) return;
      _showMessage(appErrorMessage(error), success: false);
    }
  }

  Future<void> _updateAvailability() async {
    final restaurant = _selectedRestaurant;
    if (restaurant == null) {
      _showMessage('Əvvəlcə restoran seçin.', success: false);
      return;
    }
    try {
      final message = await ref
          .read(ownerDashboardActionsProvider.notifier)
          .updateAvailability(
            restaurantId: restaurant.id,
            availability: _draftAvailability,
          );
      if (!mounted) return;
      _showMessage(message ?? 'Boş masa saatları yeniləndi.');
      await _loadData();
    } on AppException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, success: false);
    } catch (error) {
      if (!mounted) return;
      _showMessage(appErrorMessage(error), success: false);
    }
  }

  Future<void> _editReviewReply(Review review) async {
    final restaurant = _selectedRestaurant;
    if (restaurant == null) return;
    _reviewReplyController.text = review.ownerReply;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Owner reply'),
          content: TextField(
            controller: _reviewReplyController,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Write a visible public reply for this review',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    if (saved != true) return;
    try {
      await ref.read(ownerDashboardActionsProvider.notifier).updateReviewReply(
        restaurantId: restaurant.id,
        reviewCreatedAt: review.createdAt,
        reviewer: review.reviewer,
        comment: review.comment,
        ownerReply: _reviewReplyController.text.trim(),
      );
      if (!mounted) return;
      _showMessage('Review reply updated.');
      await _loadSelectedRestaurantReviews();
    } on AppException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, success: false);
    } catch (error) {
      if (!mounted) return;
      _showMessage(appErrorMessage(error), success: false);
    }
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppDesignSystem.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: AppDesignSystem.textMuted),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppDesignSystem.primary),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: AppDesignSystem.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _panel({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppDesignSystem.borderSoft),
        boxShadow: const [
          BoxShadow(
            color: AppDesignSystem.shadowSubtle,
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }

  Widget _reservationStatusBadge(String status) {
    final normalized = status.toLowerCase();
    final isConfirmed = normalized == 'confirmed';
    final isCancelled = normalized == 'cancelled';
    final isCheckedIn = normalized == 'checked_in';
    final color = isConfirmed
        ? Colors.green
        : isCancelled
        ? Colors.redAccent
        : isCheckedIn
        ? AppDesignSystem.primary
        : Colors.orangeAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }

  Map<String, int> _reservationStatusSummary() {
    final summary = <String, int>{};
    for (final reservation in _recentReservations) {
      summary.update(
        reservation.status,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    return summary;
  }

  Map<int, int> _popularHours() {
    final summary = <int, int>{};
    for (final reservation in _recentReservations) {
      summary.update(
        reservation.scheduledAt.hour,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    return summary;
  }

  InputDecoration _adminFieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: AppDesignSystem.textMuted,
        fontWeight: FontWeight.w600,
      ),
      floatingLabelStyle: const TextStyle(
        color: AppDesignSystem.primary,
        fontWeight: FontWeight.w700,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppDesignSystem.borderSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppDesignSystem.primary,
          width: 1.4,
        ),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppDesignSystem.borderSoft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final restaurant = _selectedRestaurant;
    final notificationService = ref.watch(notificationServiceProvider);
    final runningActions = ref.watch(ownerActionStatusProvider);
    final isSubmittingOwner = runningActions.contains('submitOwner');
    final isUpdatingMenu = runningActions.contains('updateMenu');
    final isUpdatingImages = runningActions.contains('updateImages');
    final isUpdatingPrice = runningActions.contains('updatePrice');
    final isUpdatingAvailability = runningActions.contains('updateAvailability');
    final isUpdatingReviewReply = runningActions.contains('reviewReply');
    final isRunningMetadataBackfill =
        runningActions.contains('metadataBackfill');
    final ownerTheme = Theme.of(context).copyWith(
      textTheme: Theme.of(context).textTheme.apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: const TextStyle(
          color: AppDesignSystem.textMuted,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: const TextStyle(
          color: AppDesignSystem.primary,
          fontWeight: FontWeight.w700,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppDesignSystem.borderSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppDesignSystem.primary, width: 1.4),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppDesignSystem.borderSoft),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        textColor: Colors.white,
        iconColor: AppDesignSystem.primary,
      ),
      chipTheme: Theme.of(context).chipTheme.copyWith(
        backgroundColor: AppDesignSystem.surfaceMuted,
        selectedColor: AppDesignSystem.primary.withValues(alpha: 0.16),
        secondaryLabelStyle: const TextStyle(
          color: AppDesignSystem.primary,
          fontWeight: FontWeight.w700,
        ),
        labelStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        side: const BorderSide(color: AppDesignSystem.borderSoft),
      ),
    );

    return DefaultTabController(
      length: 3,
      child: Scaffold(
	        backgroundColor: AppDesignSystem.background,
	        appBar: AppBar(
	          title: Text(loc.translate('ownerDashboardTitle')),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Add'),
              Tab(text: 'Manage'),
            ],
          ),
        ),
        body: Theme(
          data: ownerTheme,
          child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: 220,
                            child: _buildStatCard(
                              loc.translate('favoritesStat'),
                              '${_metrics?.favoriteCount ?? 0}',
                              Icons.favorite_outline,
                            ),
                          ),
                          SizedBox(
                            width: 220,
                            child: _buildStatCard(
                              loc.translate('reservationsStat'),
                              '${_metrics?.reservationCount ?? 0}',
                              Icons.event_available,
                            ),
                          ),
                          SizedBox(
                            width: 220,
                            child: _buildStatCard(
                              loc.translate('reviewsStat'),
                              '${_metrics?.reviewCount ?? 0}',
                              Icons.reviews_outlined,
                            ),
                          ),
                          SizedBox(
                            width: 220,
                            child: _buildStatCard(
                              loc.translate('averageRating'),
                              (_metrics?.averageRating ?? 0).toStringAsFixed(1),
                              Icons.star_outline,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text('Sistemdə ${_restaurants.length} restoran görünür.',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          )),
                      const SizedBox(height: 12),
                      if (restaurant != null)
                        _panel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: ListTile(
                            iconColor: AppDesignSystem.primary,
                            textColor: Colors.white,
                            subtitleTextStyle: const TextStyle(
                              color: AppDesignSystem.textMuted,
                            ),
                            leading: const Icon(Icons.storefront_outlined),
                            title: Text(restaurant.name),
                            subtitle: Text(
                              '${restaurant.city} - ${restaurant.category} - ${restaurant.priceRange}',
                            ),
                          ),
                        ),
                      if (_reservationStatusSummary().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: _reservationStatusSummary().entries
                              .map(
                                (entry) => SizedBox(
                                  width: 170,
                                  child: _buildStatCard(
                                    'Status: ${entry.key}',
                                    '${entry.value}',
                                    Icons.query_stats_outlined,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      if (_popularHours().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _panel(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'En populyar saatlar',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _popularHours().entries.map((entry) {
                                    return Chip(
                                      backgroundColor: AppDesignSystem.surfaceMuted,
                                      label: Text(
                                        '${entry.key.toString().padLeft(2, '0')}:00 - ${entry.value}',
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _panel(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: ListTile(
                          iconColor: AppDesignSystem.primary,
                          textColor: Colors.white,
                          subtitleTextStyle: const TextStyle(
                            color: AppDesignSystem.textMuted,
                          ),
                          leading: const Icon(Icons.notifications_active_outlined),
                          title: const Text('Push status'),
                          subtitle: Text(
                            notificationService.supportsPushToken
                                ? (_fcmToken == null
                                      ? 'FCM token hele hazir deyil.'
                                      : 'Token: ${_fcmToken!.substring(0, _fcmToken!.length > 24 ? 24 : _fcmToken!.length)}...')
                                : 'Web build FCM token yaratmır. Push test üçün Android və ya iPhone build istifadə et.',
                          ),
                          trailing: OutlinedButton(
                            onPressed: () async {
                              if (!notificationService.supportsLocalPreview) {
                                _showMessage(
                                  'Chrome üzərində push preview yoxdur. Test üçün telefonu və ya emulatoru istifadə et.',
                                  success: false,
                                );
                                return;
                              }
                              try {
                                await notificationService.showLocalNotification(
                                  title: 'Test bildirisi',
                                  body: 'Push preview owner paneldən göndərildi.',
                                );
                                if (!mounted) return;
                                _showMessage('Test bildirişi göndərildi.');
                              } catch (error) {
                                if (!mounted) return;
                                _showMessage(
                                  'Push test ugursuz oldu: ${appErrorMessage(error)}',
                                  success: false,
                                );
                              }
                            },
                            child: const Text('Test et'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _panel(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Search metadata backfill',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Köhnə restoranlar üçün axtarış metadata sahələrini doldur.',
                                    style: TextStyle(
                                      color: AppDesignSystem.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            FilledButton(
                              onPressed: isRunningMetadataBackfill
                                  ? null
                                  : () async {
                                      try {
                                        final message = await ref
                                            .read(
                                              ownerDashboardActionsProvider
                                                  .notifier,
                                            )
                                            .runMetadataBackfill();
                                        if (!mounted) return;
                                        _showMessage(message);
                                      } on AppException catch (error) {
                                        if (!mounted) return;
                                        _showMessage(
                                          error.message,
                                          success: false,
                                        );
                                      } catch (error) {
                                        if (!mounted) return;
                                        _showMessage(
                                          appErrorMessage(error),
                                          success: false,
                                        );
                                      }
                                    },
                              child: Text(
                                isRunningMetadataBackfill
                                    ? 'İşləyir...'
                                    : 'Backfill et',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Sürətli owner idarəsi',
	                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
	                          color: Colors.white,
	                          fontWeight: FontWeight.w700,
	                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _buildQuickActionCard(
                            icon: Icons.playlist_add_check_rounded,
                            title: 'Menyunu yenile',
                            subtitle:
                                'Yeni yeməkləri draft olaraq əlavə edib bir dəfə göndər.',
                          ),
                          _buildQuickActionCard(
                            icon: Icons.photo_library_outlined,
                            title: 'Şəkilləri yenilə',
                            subtitle:
                                'Interyer və yemək şəkillərini ayrı idarə et.',
                          ),
                          _buildQuickActionCard(
                            icon: Icons.schedule_outlined,
                            title: 'Saatları yenilə',
                            subtitle:
                                'Boş masa saatlarını tez aktivləşdir və söndür.',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        loc.translate('submissionsTitle'),
	                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
	                          color: Colors.white,
	                          fontWeight: FontWeight.w700,
	                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_recentSubmissions.isEmpty)
                        _panel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: const ListTile(
                            iconColor: AppDesignSystem.primary,
                            textColor: Colors.white,
                            leading: Icon(Icons.inbox_outlined),
                            title: Text('Hələ owner göndərişi yoxdur.'),
                          ),
                        )
                      else
                        ..._recentSubmissions.map(
                          (submission) => _panel(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: ListTile(
                              iconColor: AppDesignSystem.primary,
                              textColor: Colors.white,
                              subtitleTextStyle: const TextStyle(
                                color: AppDesignSystem.textMuted,
                              ),
                              leading: const Icon(Icons.storefront_outlined),
                              title: Text(submission.restaurant),
                              subtitle: Text(
                                '${submission.city} - ${submission.category} - ${submission.createdAt.day.toString().padLeft(2, '0')}.${submission.createdAt.month.toString().padLeft(2, '0')}.${submission.createdAt.year}',
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        'Son rezervasiyalar',
	                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
	                          color: Colors.white,
	                          fontWeight: FontWeight.w700,
	                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_recentReservations.isEmpty)
                        _panel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: const ListTile(
                            iconColor: AppDesignSystem.primary,
                            textColor: Colors.white,
                            leading: Icon(Icons.event_busy_outlined),
                            title: Text('Hələ rezervasiya yoxdur.'),
                          ),
                        )
                      else
                        ..._recentReservations.map(
                          (reservation) => _panel(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.event_available),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          reservation.restaurantName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      _reservationStatusBadge(reservation.status),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${reservation.city} - ${reservation.guests} nəfər - ${reservation.scheduledAt.day.toString().padLeft(2, '0')}.${reservation.scheduledAt.month.toString().padLeft(2, '0')}.${reservation.scheduledAt.year} ${reservation.scheduledAt.hour.toString().padLeft(2, '0')}:${reservation.scheduledAt.minute.toString().padLeft(2, '0')}',
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    reservation.guestName.isEmpty
                                        ? reservation.contact
                                        : '${reservation.guestName} - ${reservation.contact}',
                                    style: const TextStyle(color: AppDesignSystem.textMuted),
                                  ),
                                  if (reservation.note.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      reservation.note,
                                      style: const TextStyle(color: AppDesignSystem.textMuted),
                                    ),
                                  ],
                                  if (reservation.checkedInAt != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Check-in: ${reservation.checkedInAt!.day.toString().padLeft(2, '0')}.${reservation.checkedInAt!.month.toString().padLeft(2, '0')}.${reservation.checkedInAt!.year} ${reservation.checkedInAt!.hour.toString().padLeft(2, '0')}:${reservation.checkedInAt!.minute.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        color: AppDesignSystem.primary,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: reservation.status == 'checked_in'
                                              ? null
                                              : () => _updateReservationStatus(
                                                  reservation,
                                                  'checked_in',
                                                ),
                                          child: const Text('Check-in'),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: reservation.status == 'confirmed'
                                              ? null
                                              : () => _updateReservationStatus(
                                                  reservation,
                                                  'confirmed',
                                                ),
                                          child: const Text('Təsdiq et'),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: reservation.status == 'cancelled'
                                              ? null
                                              : () => _updateReservationStatus(
                                                  reservation,
                                                  'cancelled',
                                                ),
                                          child: const Text('Ləğv et'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Form(
                    key: _ownerFormKey,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Text(loc.translate('ownerFormTitle'),
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _cityController,
                          style: const TextStyle(color: Colors.white),
                          decoration: _adminFieldDecoration(loc.translate('cityLabel')),
                          validator: (value) =>
                              value == null || value.trim().isEmpty ? 'Şəhər daxil edin.' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _restaurantController,
                          style: const TextStyle(color: Colors.white),
                          decoration: _adminFieldDecoration(
                            loc.translate('restaurantNameLabel'),
                          ),
                          validator: (value) => value == null || value.trim().isEmpty
                              ? 'Restoran adı daxil edin.'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _categoryController,
                          style: const TextStyle(color: Colors.white),
                          decoration: _adminFieldDecoration(loc.translate('categoryLabel')),
                          validator: (value) => value == null || value.trim().isEmpty
                              ? 'Kateqoriya daxil edin.'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _addressController,
                          style: const TextStyle(color: Colors.white),
                          decoration: _adminFieldDecoration(loc.translate('addressLabel')),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneController,
                          style: const TextStyle(color: Colors.white),
                          decoration: _adminFieldDecoration(loc.translate('phoneLabel')),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailController,
                          style: const TextStyle(color: Colors.white),
                          decoration: _adminFieldDecoration(loc.translate('emailLabel')),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: isSubmittingOwner ? null : _submitOwnerRestaurant,
                          child: isSubmittingOwner
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('Restoranı göndər'),
                        ),
                      ],
                    ),
                  ),
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_restaurants.isEmpty)
                        _panel(
                          child: const ListTile(
                            iconColor: AppDesignSystem.primary,
                            textColor: Colors.white,
                            leading: Icon(Icons.info_outline),
                            title: Text('Əvvəlcə Add bölməsindən restoran əlavə edin.'),
                          ),
                        )
                      else ...[
                      DropdownButtonFormField<Restaurant>(
                        initialValue: restaurant,
                        style: const TextStyle(color: Colors.white),
                        dropdownColor: AppDesignSystem.surface,
                        iconEnabledColor: AppDesignSystem.primary,
                        decoration: _adminFieldDecoration('Restoran seçin'),
                        items: _restaurants
                            .map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(
                                  '${item.name} - ${item.city}',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            _applySelectedRestaurant(value, clearDrafts: true);
                          });
                          _loadSelectedRestaurantReviews();
                        },
                      ),
                      ],
                      const SizedBox(height: 20),
                      Text(loc.translate('menuManager'),
	                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
	                            color: Colors.white,
	                            fontWeight: FontWeight.w700,
	                          )),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _menuNameController,
                        decoration: const InputDecoration(
                          labelText: 'Yemək adı',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _menuDescriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Təsvir',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _menuPriceController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qiymət',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: _addDraftMenuItem,
                            child: const Text('Yemek elave et'),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isUpdatingMenu ? null : _updateMenu,
                              child: Text(isUpdatingMenu ? 'Göndərilir...' : 'Menyunu yenile'),
                            ),
                          ),
                        ],
                      ),
                      if (_draftMenu.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _draftMenu
                              .map(
                                (item) => Chip(
                                  label: Text('${item.name} - ${item.price.toStringAsFixed(1)}'),
                                  onDeleted: () => setState(() => _draftMenu.remove(item)),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 24),
                      Text(loc.translate('currentImagesTitle'),
	                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
	                            color: Colors.white,
	                            fontWeight: FontWeight.w700,
	                          )),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _imageUrlController,
                              decoration: const InputDecoration(
                                labelText: 'Şəkil URL',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _addDraftImage,
                            child: const Text('Əlavə et'),
                          ),
                        ],
                      ),
                      if (_draftImages.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _draftImages
                              .map(
                                (item) => InputChip(
                                  label: Text(Uri.tryParse(item)?.host ?? item),
                                  onDeleted: () => setState(() => _draftImages.remove(item)),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 10),
                      ],
                      ElevatedButton(
                        onPressed: isUpdatingImages ? null : _updateImages,
                        child: Text(isUpdatingImages ? 'Göndərilir...' : 'Şəkilləri yenilə'),
                      ),
                      const SizedBox(height: 24),
                      Text(loc.translate('priceRangeTitle'),
	                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
	                            color: Colors.white,
	                            fontWeight: FontWeight.w700,
	                          )),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _priceRangeController,
                        decoration: const InputDecoration(
                          labelText: 'Qiymət aralığı',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: isUpdatingPrice ? null : _updatePriceRange,
                        child: Text(isUpdatingPrice ? 'Göndərilir...' : 'Qiyməti yenilə'),
                      ),
                      const SizedBox(height: 24),
                      Text(loc.translate('availabilityManagementTitle'),
	                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
	                            color: Colors.white,
	                            fontWeight: FontWeight.w700,
	                          )),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _draftAvailability.entries
                            .map(
                              (entry) => FilterChip(
                                label: Text(entry.key),
                                selected: entry.value,
                                onSelected: (selected) {
                                  setState(() {
                                    _draftAvailability[entry.key] = selected;
                                  });
                                },
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed:
                            isUpdatingAvailability ? null : _updateAvailability,
                        child: Text(
                          isUpdatingAvailability
                              ? 'Göndərilir...'
                              : 'Saatları yenilə',
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (restaurant != null) ...[
                        Text(
                          'Review replies',
	                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
	                            color: Colors.white,
	                            fontWeight: FontWeight.w700,
	                          ),
                        ),
                        const SizedBox(height: 10),
                        if (_isLoadingSelectedReviews)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_selectedRestaurantReviews.isEmpty)
                          const Text(
                            'No reviews yet for this restaurant.',
                            style: TextStyle(color: AppDesignSystem.textMuted),
                          )
                        else
                          ..._selectedRestaurantReviews.map(
                            (review) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _panel(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            review.reviewer,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${review.rating}/5',
                                          style: const TextStyle(
                                            color: AppDesignSystem.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    if (review.verifiedVisit) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppDesignSystem.primary.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(
                                            color: AppDesignSystem.primary,
                                          ),
                                        ),
                                        child: Text(
                                          review.verificationLabel.isNotEmpty
                                              ? review.verificationLabel
                                              : 'Verified visit',
                                          style: const TextStyle(
                                            color: AppDesignSystem.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    Text(
                                      review.comment,
                                      style: const TextStyle(color: Colors.white),
                                    ),
                                    if (review.ownerReply.trim().isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        'Current reply: ${review.ownerReply}',
                                        style: const TextStyle(
                                          color: AppDesignSystem.textMuted,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: OutlinedButton(
                                        onPressed: isUpdatingReviewReply
                                            ? null
                                            : () => _editReviewReply(review),
                                        child: Text(
                                          isUpdatingReviewReply
                                              ? 'Saving...'
                                              : (review.ownerReply.trim().isEmpty
                                                  ? 'Reply'
                                                  : 'Edit reply'),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ],
              ),
        ),
      ),
    );
  }
}
