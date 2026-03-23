import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_providers.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/analytics_event.dart';
import '../../../models/city.dart';
import '../../../models/restaurant.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/app_exception.dart';
import '../../../widgets/premium_ui.dart';
import '../../../widgets/restaurant_card.dart';
import '../../../widgets/restaurant_card_skeleton.dart';
import 'city_map_page.dart';
import 'restaurant_detail_page.dart';

typedef FilterPredicate = bool Function(Restaurant);

class _FilterOption {
  final String key;
  final String labelKey;
  final FilterPredicate predicate;

  _FilterOption({
    required this.key,
    required this.labelKey,
    required this.predicate,
  });
}

double _parsePricePoint(String text) {
  final matches = RegExp(r'(\d+)').allMatches(text);
  if (matches.isEmpty) return 0;
  final numbers = matches
      .map((match) => int.tryParse(match.group(1) ?? '') ?? 0)
      .toList();
  if (numbers.length == 1) return numbers.first.toDouble();
  final average = numbers.reduce((a, b) => a + b) / numbers.length;
  return average.toDouble();
}

class CityRestaurantsPage extends ConsumerStatefulWidget {
  final City city;

  const CityRestaurantsPage({super.key, required this.city});

  @override
  ConsumerState<CityRestaurantsPage> createState() => _CityRestaurantsPageState();
}

class _CityRestaurantsPageState extends ConsumerState<CityRestaurantsPage> {
  final TextEditingController _searchController = TextEditingController();
  final SpeechToText _speech = SpeechToText();
  Position? _currentPosition;
  bool _isLocating = false;
  bool _isListeningSearch = false;
  String? _locationMessage;
  String? _voiceStatusMessage;
  static const double _nearbyRadiusMeters = 5000.0;
  StreamSubscription<RemoteMessage>? _notificationSubscription;

  List<_FilterOption> _filterOptions(Set<String> favorites) => [
    _FilterOption(
      key: 'family',
      labelKey: 'filterFamily',
      predicate: (restaurant) {
        final env = restaurant.environment.toLowerCase();
        final category = restaurant.category.toLowerCase();
        return env.contains('ailə') || category.contains('family');
      },
    ),
    _FilterOption(
      key: 'club',
      labelKey: 'filterClub',
      predicate: (restaurant) =>
          restaurant.environment.toLowerCase().contains('club') ||
          restaurant.category.toLowerCase().contains('club'),
    ),
    _FilterOption(
      key: 'fastfood',
      labelKey: 'filterFastFood',
      predicate: (restaurant) {
        final category = restaurant.category.toLowerCase();
        return category.contains('fast food') || category.contains('fast');
      },
    ),
    _FilterOption(
      key: 'music',
      labelKey: 'filterMusic',
      predicate: (restaurant) => restaurant.hasLiveMusic,
    ),
    _FilterOption(
      key: 'cheap',
      labelKey: 'filterCheap',
      predicate: (restaurant) => _parsePricePoint(restaurant.priceRange) <= 20,
    ),
    _FilterOption(
      key: 'expensive',
      labelKey: 'filterExpensive',
      predicate: (restaurant) => _parsePricePoint(restaurant.priceRange) >= 40,
    ),
    _FilterOption(
      key: 'open',
      labelKey: 'filterOpen',
      predicate: (restaurant) => restaurant.isOpen,
    ),
    _FilterOption(
      key: 'today',
      labelKey: 'filterToday',
      predicate: (restaurant) => _hasCurrentAvailability(restaurant),
    ),
    _FilterOption(
      key: 'favorites',
      labelKey: 'filterFavorites',
      predicate: (restaurant) => favorites.contains(restaurant.id),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _notificationSubscription =
        ref.read(notificationServiceProvider).onMessage.listen(_showNotification);
  }

  bool _hasCurrentAvailability(Restaurant restaurant) {
    if (restaurant.availability.isEmpty) return false;
    final now = TimeOfDay.now();
    final key = '${now.hour.toString().padLeft(2, '0')}:00';
    return restaurant.availability[key] == true;
  }

  Future<void> _toggleFavorite(Restaurant restaurant) async {
    final id = restaurant.id;
    final favorites = ref.read(favoritesControllerProvider).valueOrNull ?? {};
    final wasFavorite = favorites.contains(id);
    await ref.read(favoritesControllerProvider.notifier).toggle(id);
    if (mounted) {
      final loc = AppLocalizations.of(context)!;
      final messageKey =
          wasFavorite ? 'favoriteActionRemoved' : 'favoriteActionAdded';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            loc.translate(messageKey, args: {'name': restaurant.name}),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
    final action = wasFavorite ? 'removed' : 'added';
    if (!wasFavorite) {
      await ref.read(loyaltyStoreProvider).award(
        action: 'Favorit əlavə edildi',
        points: 5,
      );
    }
    await ref.read(analyticsStoreProvider).log(
      AnalyticsEvent(
        type: 'favorite',
        detail:
            'restaurant:$id name:${Uri.encodeComponent(restaurant.name)} action:$action',
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    _searchController.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _toggleVoiceSearch() async {
    final loc = AppLocalizations.of(context)!;
    if (_isListeningSearch) {
      await _speech.stop();
      if (mounted) {
        setState(() {
          _isListeningSearch = false;
          _voiceStatusMessage = loc.translate('voiceSearchStopped');
        });
      }
      return;
    }

    setState(() {
      _voiceStatusMessage = null;
    });

    final available = await _speech.initialize(
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListeningSearch = false);
        }
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _isListeningSearch = false;
          _voiceStatusMessage = loc.translate(
            'voiceSearchError',
            args: {'error': error.errorMsg},
          );
        });
      },
    );
    if (!available) {
      setState(() {
        _isListeningSearch = false;
        _voiceStatusMessage = loc.translate('voiceSearchUnavailable');
      });
      return;
    }

    final localeId = await _speechLocaleId();
    setState(() {
      _isListeningSearch = true;
      _voiceStatusMessage = loc.translate('voiceSearchListening');
    });
    await _speech.listen(
      localeId: localeId,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.search,
      ),
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _searchController.text = result.recognizedWords;
          _searchController.selection = TextSelection.fromPosition(
            TextPosition(offset: _searchController.text.length),
          );
          if (!result.finalResult && result.recognizedWords.trim().isNotEmpty) {
            _voiceStatusMessage = null;
          }
          if (result.finalResult) {
            _isListeningSearch = false;
            _voiceStatusMessage = result.recognizedWords.trim().isEmpty
                ? loc.translate('voiceSearchNoMatch')
                : null;
          }
        });
      },
    );
  }

  Future<String> _speechLocaleId() async {
    final languageCode = Localizations.localeOf(context).languageCode;
    final locales = await _speech.locales();
    final preferred = switch (languageCode) {
      'ru' => 'ru_RU',
      'en' => 'en_US',
      'tr' => 'tr_TR',
      _ => 'az_AZ',
    };
    if (locales.any((locale) => locale.localeId == preferred)) {
      return preferred;
    }
    if (locales.any((locale) => locale.localeId == 'en_US')) {
      return 'en_US';
    }
    return locales.isNotEmpty ? locales.first.localeId : preferred;
  }

  void _showNotification(RemoteMessage message) {
    if (!mounted) return;
    final loc = AppLocalizations.of(context)!;
    final title = message.notification?.title ??
        loc.translate('notificationNewRestaurantTitle');
    final body =
        message.notification?.body ?? loc.translate('notificationNewRestaurantBody');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title\n$body'),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  List<Restaurant> _applyFilters(
    List<Restaurant> restaurants,
    Set<String> favorites,
    RestaurantDiscoveryState discovery,
    String search,
  ) {
    final filtered = restaurants.where((restaurant) {
      if (!_matchesSearchIntent(restaurant, search)) {
        return false;
      }
      for (final key in discovery.activeFilters) {
        final option = _filterOptions(favorites).firstWhere((it) => it.key == key);
        if (!option.predicate(restaurant)) return false;
      }
      if (discovery.selectedCategory != 'all' &&
          restaurant.category.toLowerCase() != discovery.selectedCategory) {
        return false;
      }
      if (!_matchesPriceBand(restaurant, discovery.selectedPriceBand)) {
        return false;
      }
      if (restaurant.rating < discovery.minimumRating) {
        return false;
      }
      if (discovery.nearbyOnly && _currentPosition != null) {
        final distance = _distanceFor(restaurant);
        if (distance == null || distance > _nearbyRadiusMeters) return false;
      }
      if (discovery.distanceLimitKm != null) {
        final distance = _distanceFor(restaurant);
        if (distance == null || distance > discovery.distanceLimitKm! * 1000) {
          return false;
        }
      }
      return true;
    }).toList();
    filtered.sort((a, b) {
      final sponsorship = _sponsorshipWeight(b).compareTo(_sponsorshipWeight(a));
      if (sponsorship != 0) return sponsorship;
      return b.rating.compareTo(a.rating);
    });
    return filtered;
  }

  bool _matchesSearchIntent(Restaurant restaurant, String search) {
    if (search.isEmpty) return true;
    final normalized = search.toLowerCase().trim();
    final tokens = normalized
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList();
    final haystack = [
      restaurant.name,
      restaurant.category,
      restaurant.environment,
      restaurant.description,
      restaurant.address,
    ].join(' ').toLowerCase();

    for (final token in tokens) {
      switch (token) {
        case 'cheap':
        case 'budget':
        case 'ucuz':
          if (_parsePricePoint(restaurant.priceRange) > 20) return false;
          continue;
        case 'expensive':
        case 'luxury':
        case 'fine':
          if (_parsePricePoint(restaurant.priceRange) < 40 &&
              !haystack.contains('fine dining')) {
            return false;
          }
          continue;
        case 'open':
        case 'opennow':
          if (!_hasCurrentAvailability(restaurant) && !restaurant.isOpen) {
            return false;
          }
          continue;
        case 'family':
        case 'aile':
          if (!restaurant.environment.toLowerCase().contains('ail') &&
              !restaurant.category.toLowerCase().contains('family')) {
            return false;
          }
          continue;
        case 'music':
        case 'live':
          if (!restaurant.hasLiveMusic &&
              !restaurant.environment.toLowerCase().contains('music')) {
            return false;
          }
          continue;
        case 'romantic':
        case 'date':
          if (!haystack.contains('romantic') && !haystack.contains('cozy')) {
            return false;
          }
          continue;
        case 'night':
        case 'nightlife':
          if (!haystack.contains('club') && !haystack.contains('night')) {
            return false;
          }
          continue;
        case 'wifi':
        case 'parking':
        case 'outdoor':
          if (!haystack.contains(token) &&
              (token != 'outdoor' || !restaurant.isOutdoor)) {
            return false;
          }
          continue;
        default:
          if (!haystack.contains(token)) {
            return false;
          }
      }
    }
    return true;
  }

  int _sponsorshipWeight(Restaurant restaurant) {
    if (!restaurant.isSponsored) return 0;
    switch (restaurant.sponsorshipTier) {
      case 'gold':
        return 3;
      case 'silver':
        return 2;
      default:
        return 1;
    }
  }

  bool _matchesPriceBand(Restaurant restaurant, String selectedPriceBand) {
    final price = _parsePricePoint(restaurant.priceRange);
    switch (selectedPriceBand) {
      case 'budget':
        return price <= 20;
      case 'mid':
        return price > 20 && price < 40;
      case 'premium':
        return price >= 40;
      default:
        return true;
    }
  }

  List<String> _availableCategories(List<Restaurant> restaurants) {
    final categories = restaurants
        .map((restaurant) => restaurant.category.trim().toLowerCase())
        .where((category) => category.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return categories;
  }

  Widget _priceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }

  Future<void> _showModernFilters(
    List<Restaurant> restaurants,
    RestaurantDiscoveryState discovery,
  ) async {
    String tempCategory = discovery.selectedCategory;
    String tempPriceBand = discovery.selectedPriceBand;
    double tempRating = discovery.minimumRating;
    double? tempDistanceLimitKm = discovery.distanceLimitKm;
    final categories = _availableCategories(restaurants);
    final controller = ref.read(
      cityRestaurantDiscoveryProvider(widget.city.name).notifier,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF151A2E),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Center(
                          child: Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                              color: const Color(0xFF30375D),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: Text(
                            'Filter',
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'Category',
                          style: Theme.of(
                            context,
                          ).textTheme.titleSmall?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _modernSheetChip(
                              label: 'All',
                              selected: tempCategory == 'all',
                              onTap: () => setSheetState(() => tempCategory = 'all'),
                            ),
                            for (final category in categories)
                              _modernSheetChip(
                                label: _titleCase(category),
                                selected: tempCategory == category,
                                onTap: () => setSheetState(() => tempCategory = category),
                              ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'Price',
                          style: Theme.of(
                            context,
                          ).textTheme.titleSmall?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _modernPriceChip(
                              label: '\$',
                              selected: tempPriceBand == 'budget',
                              onTap: () => setSheetState(() => tempPriceBand = 'budget'),
                            ),
                            _modernPriceChip(
                              label: '\$\$',
                              selected: tempPriceBand == 'mid',
                              onTap: () => setSheetState(() => tempPriceBand = 'mid'),
                            ),
                            _modernPriceChip(
                              label: '\$\$\$',
                              selected: tempPriceBand == 'premium',
                              onTap: () => setSheetState(() => tempPriceBand = 'premium'),
                            ),
                            _modernSheetChip(
                              label: 'All',
                              selected: tempPriceBand == 'all',
                              onTap: () => setSheetState(() => tempPriceBand = 'all'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'Minimum Rating',
                          style: Theme.of(
                            context,
                          ).textTheme.titleSmall?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: List.generate(10, (index) {
                            final value = index + 1;
                            return _modernSheetChip(
                              label: '$value',
                              selected: tempRating == value / 2,
                              onTap: () => setSheetState(() => tempRating = value / 2),
                            );
                          }),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'Distance',
                          style: Theme.of(
                            context,
                          ).textTheme.titleSmall?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _modernSheetChip(
                              label: 'Any',
                              selected: tempDistanceLimitKm == null,
                              onTap: () => setSheetState(() => tempDistanceLimitKm = null),
                            ),
                            for (final distance in const [1.0, 3.0, 5.0, 10.0])
                              _modernSheetChip(
                                label: '${distance.toStringAsFixed(0)} km',
                                selected: tempDistanceLimitKm == distance,
                                onTap: () =>
                                    setSheetState(() => tempDistanceLimitKm = distance),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  controller.clearAdvancedFilters();
                                  Navigator.of(sheetContext).pop();
                                },
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(56),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                                child: const Text('Reset'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 84,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: () {
                                  controller.setCategory(tempCategory);
                                  controller.setPriceBand(tempPriceBand);
                                  controller.setMinimumRating(tempRating);
                                  controller.setDistanceLimitKm(tempDistanceLimitKm);
                                  Navigator.of(sheetContext).pop();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppDesignSystem.primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  padding: EdgeInsets.zero,
                                ),
                                child: const Icon(Icons.check, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _modernPriceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppDesignSystem.primary.withValues(alpha: 0.22)
              : const Color(0xFF20284B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppDesignSystem.primary
                : const Color(0xFF30375D),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppDesignSystem.primary : Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _modernSheetChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppDesignSystem.primary.withValues(alpha: 0.22)
              : const Color(0xFF20284B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppDesignSystem.primary
                : const Color(0xFF30375D),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppDesignSystem.primary : Colors.white,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  String _titleCase(String value) {
    if (value.isEmpty) return value;
    return value
        .split(' ')
        .map((part) {
          if (part.isEmpty) return part;
          return '${part[0].toUpperCase()}${part.substring(1)}';
        })
        .join(' ');
  }

  double? _distanceFor(Restaurant restaurant) {
    if (_currentPosition == null ||
        restaurant.latitude == null ||
        restaurant.longitude == null) {
      return null;
    }
    return Geolocator.distanceBetween(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      restaurant.latitude!,
      restaurant.longitude!,
    );
  }

  String _formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.toStringAsFixed(0)} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  Future<void> _enableNearbyFiltering() async {
    final controller = ref.read(
      cityRestaurantDiscoveryProvider(widget.city.name).notifier,
    );
    setState(() {
      _isLocating = true;
      _locationMessage = null;
    });

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const AppException('İcazə verilmir');
      }
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      final allRestaurants = await ref.read(restaurantsProvider.future);
      final restaurants = allRestaurants
          .where((restaurant) => restaurant.city == widget.city.name)
          .toList();
      Restaurant? nearbyCampaign;
      for (final restaurant in restaurants) {
        if (restaurant.campaigns.isEmpty ||
            restaurant.latitude == null ||
            restaurant.longitude == null) {
          continue;
        }
        final distance = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          restaurant.latitude!,
          restaurant.longitude!,
        );
        if (distance <= _nearbyRadiusMeters) {
          nearbyCampaign = restaurant;
          break;
        }
      }
      setState(() {
        _currentPosition = position;
        _isLocating = false;
        _locationMessage = loc?.translate('nearbyStatus');
      });
      controller.setNearbyOnly(true);
      if (nearbyCampaign != null && nearbyCampaign.campaigns.isNotEmpty) {
        await ref.read(notificationServiceProvider).showNearbyCampaignNotification(
          restaurantName: nearbyCampaign.name,
          campaignTitle: nearbyCampaign.campaigns.first.title,
        );
      }
    } on AppException catch (error) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _isLocating = false;
        _locationMessage =
            loc?.translate(
              'locationDenied',
              args: {'error': error.message},
            ) ??
            'Yer tapilmadi: ${error.message}';
      });
    } catch (error) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _isLocating = false;
        _locationMessage =
            loc?.translate(
              'locationDenied',
              args: {'error': appErrorMessage(error)},
            ) ??
            'Yer tapilmadi.';
      });
      controller.setNearbyOnly(false);
    }
  }

  void _disableNearbyFiltering() {
    ref
        .read(cityRestaurantDiscoveryProvider(widget.city.name).notifier)
        .setNearbyOnly(false);
    setState(() {
      _locationMessage = null;
    });
  }

  Future<void> _openRestaurantOnMap(Restaurant restaurant) async {
    final uri = restaurant.latitude != null && restaurant.longitude != null
        ? Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=${restaurant.latitude},${restaurant.longitude}',
          )
        : Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent("${restaurant.name} ${restaurant.address}")}',
          );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _openCityMap(List<Restaurant> restaurants) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            CityMapPage(city: widget.city, restaurants: restaurants),
      ),
    );
  }

  Future<void> _navigateToRestaurant(Restaurant restaurant) async {
    if (restaurant.latitude == null || restaurant.longitude == null) return;
    final origin = _currentPosition != null
        ? '${_currentPosition!.latitude},${_currentPosition!.longitude}'
        : '';
    final destination = '${restaurant.latitude},${restaurant.longitude}';
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&origin=$origin&destination=$destination',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _showRestaurantDetail(Restaurant restaurant) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RestaurantDetailPage(restaurant: restaurant),
      ),
    );
  }

  List<Restaurant> _nearestRestaurants(List<Restaurant> restaurants) {
    if (_currentPosition == null) return [];
    final List<MapEntry<Restaurant, double>> pairs = restaurants
        .map((restaurant) {
          final distance = _distanceFor(restaurant);
          return distance == null ? null : MapEntry(restaurant, distance);
        })
        .whereType<MapEntry<Restaurant, double>>()
        .toList();
    pairs.sort((a, b) => a.value.compareTo(b.value));
    return pairs.take(3).map((entry) => entry.key).toList();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final restaurantsAsync = ref.watch(restaurantsProvider);
    final favoritesAsync = ref.watch(favoritesControllerProvider);
    final discovery = ref.watch(cityRestaurantDiscoveryProvider(widget.city.name));
    final discoveryController = ref.read(
      cityRestaurantDiscoveryProvider(widget.city.name).notifier,
    );
    final favorites = favoritesAsync.valueOrNull ?? const <String>{};
    return Scaffold(
      backgroundColor: AppDesignSystem.scaffoldDark,
      appBar: AppBar(
        title: Text(
          loc.translate('restaurantsInCity', args: {'city': widget.city.name}),
        ),
      ),
      body: restaurantsAsync.when(
        loading: () => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          itemCount: 4,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, _) => const RestaurantCardSkeleton(),
        ),
        error: (error, _) => Center(child: Text('Xeta: $error')),
        data: (allRestaurants) {
          final restaurants = allRestaurants
              .where((restaurant) => restaurant.city == widget.city.name)
              .toList();
          return PremiumScaffoldBackground(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _searchController,
              builder: (context, value, _) {
                final filtered = _applyFilters(
                  restaurants,
                  favorites,
                  discovery,
                  value.text.trim().toLowerCase(),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PremiumPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PremiumSectionHeader(
                            title: widget.city.name,
                            subtitle:
                                '${filtered.length} restaurants with premium discovery, map, filters and booking.',
                            trailing: PremiumBadge(
                              label: discovery.advancedFilterCount == 0
                                  ? 'Live'
                                  : '${discovery.advancedFilterCount} active',
                              icon: Icons.tune,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _searchController,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: loc.translate('searchHint'),
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: IconButton(
                                tooltip: _isListeningSearch
                                    ? loc.translate('voiceSearchStopped')
                                    : loc.translate('voiceSearchListening'),
                                onPressed: _toggleVoiceSearch,
                                icon: Icon(
                                  _isListeningSearch ? Icons.mic : Icons.mic_none,
                                  color: _isListeningSearch
                                      ? AppDesignSystem.primary
                                      : AppDesignSystem.textMuted,
                                ),
                              ),
                            ),
                          ),
                          if (_voiceStatusMessage != null || _isListeningSearch) ...[
                            const SizedBox(height: 12),
                            Text(
                              _voiceStatusMessage ??
                                  loc.translate('voiceSearchListening'),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: _isListeningSearch
                                        ? AppDesignSystem.primary
                                        : AppDesignSystem.textMuted,
                                  ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: _filterOptions(favorites)
                                .map(
                                  (option) => PremiumToggleChip(
                                    label: loc.translate(option.labelKey),
                                    selected:
                                        discovery.activeFilters.contains(option.key),
                                    onTap: () => discoveryController.toggleFilter(
                                      option.key,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  icon: const Icon(Icons.tune),
                                  label: Text(
                                    discovery.advancedFilterCount == 0
                                        ? 'Filter studio'
                                        : 'Filter studio (${discovery.advancedFilterCount})',
                                  ),
                                  onPressed: () =>
                                      _showModernFilters(restaurants, discovery),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  icon: Icon(
                                    discovery.nearbyOnly
                                        ? Icons.location_off_outlined
                                        : Icons.near_me,
                                  ),
                                  label: Text(
                                    discovery.nearbyOnly
                                        ? loc.translate('nearbyDisable')
                                        : loc.translate('nearbyEnable'),
                                  ),
                                  onPressed: _isLocating
                                      ? null
                                      : () {
                                          if (discovery.nearbyOnly) {
                                            _disableNearbyFiltering();
                                          } else {
                                            _enableNearbyFiltering();
                                          }
                                        },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.map_outlined),
                                  label: Text(loc.translate('mapButton')),
                                  onPressed: () => _openCityMap(filtered),
                                ),
                              ),
                            ],
                          ),
                          if (_isLocating) ...[
                            const SizedBox(height: 12),
                            const LinearProgressIndicator(),
                          ],
                          if (_locationMessage != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _locationMessage!,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppDesignSystem.textSoft),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_currentPosition != null) ...[
                      const SizedBox(height: 14),
                      PremiumPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PremiumSectionHeader(
                              title: loc.translate('nearestHeading'),
                              subtitle:
                                  'Fast route actions for the nearest available venues.',
                            ),
                            const SizedBox(height: 10),
                            ..._nearestRestaurants(restaurants).map((restaurant) {
                              final distance = _distanceFor(restaurant);
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                textColor: Colors.white,
                                subtitleTextStyle: const TextStyle(
                                  color: AppDesignSystem.textMuted,
                                ),
                                title: Text(restaurant.name),
                                subtitle: Text(
                                  distance == null
                                      ? 'Distance unavailable'
                                      : _formatDistance(distance),
                                ),
                                trailing: IconButton(
                                  onPressed: () => _navigateToRestaurant(restaurant),
                                  icon: const Icon(
                                    Icons.navigation_outlined,
                                    color: AppDesignSystem.primary,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: PremiumSectionHeader(
                        title: loc.translate(
                          'resultsSummary',
                          args: {
                            'count': filtered.length.toString(),
                            'total': restaurants.length.toString(),
                          },
                        ),
                        subtitle:
                            'Sorted by sponsorship and rating with direct card actions.',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Text(
                                loc.translate('resultsNone'),
                                style: const TextStyle(color: Colors.white),
                              ),
                            )
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final restaurant = filtered[index];
                                final distance = _distanceFor(restaurant);
                                final distanceLabel = distance == null
                                    ? null
                                    : _formatDistance(distance);
                                return RestaurantCard(
                                  restaurant: restaurant,
                                  isFavorite: favorites.contains(restaurant.id),
                                  onFavoriteTapped: () => _toggleFavorite(restaurant),
                                  onTap: () => _showRestaurantDetail(restaurant),
                                  onDoubleTap: () => _openRestaurantOnMap(restaurant),
                                  distanceLabel: distanceLabel,
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

