import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../app/app_providers.dart';
import '../../../data/ai_recommendation_service.dart';
import '../../../data/cities.dart';
import '../../../data/growth_store.dart';
import '../../../data/reservation_store.dart';
import '../../../data/saved_lists_store.dart';
import '../../admin/admin.dart';
import '../discovery.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/city.dart';
import '../../../models/restaurant.dart';
import '../../../notifications/notification_service.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/app_exception.dart';
import '../../../utils/share_links.dart';
import '../../../widgets/premium_ui.dart';
import '../../../widgets/shimmer_loading.dart';
import 'city_list_support.dart';
import 'city_list_widgets.dart';
import 'home_drawer.dart';
import 'home_sections.dart';
import 'shared_saved_list_page.dart';

final _cityListDerivedDataProvider =
    Provider.family<_CityListDerivedData, _CityListDerivedRequest>((ref, request) {
      final recommendationService = ref.watch(recommendationServiceProvider);
      return _CityListDerivedData(
        restaurants: request.restaurants,
        favoriteIds: Set<String>.from(request.favoriteIds),
        query: request.query,
        latitude: request.latitude,
        longitude: request.longitude,
        recommendations: recommendationService.recommend(
          restaurants: request.restaurants,
          favoriteIds: request.favoriteIds,
          currentPosition: request.currentPosition,
          context: const RecommendationContext(),
          limit: 5,
        ),
        explainedRecommendations: recommendationService.explainRecommendations(
          restaurants: request.restaurants,
          favoriteIds: request.favoriteIds,
          currentPosition: request.currentPosition,
          context: const RecommendationContext(),
          limit: 5,
        ),
        trendingReels: _trendingReelsForCityList(request.restaurants),
        topTen: _topTenRestaurantsForCityList(request.restaurants),
        counts: _buildRestaurantCountsForCityList(request.restaurants),
        citiesToShow: _filteredCitiesForCityList(request.restaurants, request.query),
        popular: _popularRestaurantsForCityList(request.restaurants),
        trending: _trendingRestaurantsForCityList(request.restaurants),
        topRated: _topRatedRestaurantsForCityList(request.restaurants),
        newRestaurants: _newRestaurantsForCityList(request.restaurants),
        fineDining: request.restaurants
            .where((restaurant) {
              final category = restaurant.category.toLowerCase();
              final environment = restaurant.environment.toLowerCase();
              return category.contains('fine') ||
                  category.contains('premium') ||
                  category.contains('steak') ||
                  environment.contains('fine') ||
                  environment.contains('lux');
            })
            .take(5)
            .toList(),
        nearbyRestaurants: request.currentPosition == null
            ? const <Restaurant>[]
            : _nearbyRestaurantsForCityList(request.restaurants, request.currentPosition),
      );
    });

final _cityListSearchQueryProvider = StateProvider.autoDispose<String>(
  (ref) => '',
);

final _cityListQuickFilterProvider = StateProvider.autoDispose<_HomeQuickFilter>(
  (ref) => _HomeQuickFilter.none,
);

class CityListPage extends ConsumerStatefulWidget {
  const CityListPage({super.key});

  @override
  ConsumerState<CityListPage> createState() => _CityListPageState();
}

class _CityListPageState extends ConsumerState<CityListPage> {
  final TextEditingController _searchController = TextEditingController();
  final CityVoiceSearchController _voiceSearchController =
      CityVoiceSearchController();
  final NearbyLocationService _nearbyLocationService =
      const NearbyLocationService();
  Position? _currentPosition;
  bool _isLocatingNearby = false;
  bool _isListeningSearch = false;
  String? _nearbyMessage;
  String? _voiceStatusMessage;
  bool _didRunSmartNotifications = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_handleSearchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notificationService = ref.read(notificationServiceProvider);
      _runSmartNotifications(notificationService);
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_handleSearchChanged);
    _searchController.dispose();
    _voiceSearchController.dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    final notifier = ref.read(_cityListSearchQueryProvider.notifier);
    if (notifier.state != query) {
      notifier.state = query;
    }
  }

  void _setQuickFilter(_HomeQuickFilter filter) {
    final notifier = ref.read(_cityListQuickFilterProvider.notifier);
    notifier.state =
        notifier.state == filter ? _HomeQuickFilter.none : filter;
  }

  Future<void> _runSmartNotifications(
    NotificationService notificationService,
  ) async {
    if (_didRunSmartNotifications) return;
    _didRunSmartNotifications = true;
    final reservations = await ReservationStore.instance.load();
    final now = DateTime.now();
    final upcoming = reservations.where((reservation) {
      final diff = reservation.scheduledAt.difference(now);
      return diff.inMinutes >= 0 && diff.inMinutes <= 180;
    }).toList();
    if (upcoming.isNotEmpty) {
      final next = upcoming.first;
      await notificationService.showUpcomingReservationReminder(
        restaurantName: next.restaurantName,
        scheduledLabel:
            '${next.scheduledAt.day.toString().padLeft(2, '0')}.${next.scheduledAt.month.toString().padLeft(2, '0')} ${next.scheduledAt.hour.toString().padLeft(2, '0')}:${next.scheduledAt.minute.toString().padLeft(2, '0')}',
      );
    }
    final restaurants = await ref.read(restaurantsProvider.future);
    final sponsored = restaurants.where((restaurant) => restaurant.isSponsored);
    if (sponsored.isNotEmpty) {
      final spot = sponsored.first;
      await notificationService.showSponsoredSpotlightNotification(
        restaurantName: spot.name,
        label: spot.sponsorshipLabel.isNotEmpty
            ? spot.sponsorshipLabel
            : 'Featured for you',
      );
    }
  }

  Future<void> _toggleVoiceSearch() async {
    final loc = AppLocalizations.of(context)!;
    final currentLocale = Localizations.localeOf(context);
    if (_isListeningSearch) {
      await _voiceSearchController.stop();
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

    final available = await _voiceSearchController.initialize(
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

    final localeId = await _voiceSearchController.resolveLocale(
      currentLocale,
    );
    setState(() {
      _isListeningSearch = true;
      _voiceStatusMessage = loc.translate('voiceSearchListening');
    });
    await _voiceSearchController.listen(
      localeId: localeId,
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

  List<City> _filteredCities(List<Restaurant> restaurants, String query) {
    if (query.isEmpty) return cities;
    final restaurantMatches = restaurants
        .where((restaurant) => restaurant.name.toLowerCase().contains(query))
        .map((restaurant) => restaurant.city)
        .toSet();
    return cities.where((city) {
      final cityMatch = city.name.toLowerCase().contains(query);
      final districtMatch = city.districts.any(
        (district) => district.toLowerCase().contains(query),
      );
      final restaurantNameMatch = restaurantMatches.contains(city.name);
      return cityMatch || districtMatch || restaurantNameMatch;
    }).toList();
  }

  Map<String, int> _buildRestaurantCounts(List<Restaurant> restaurants) {
    final counts = <String, int>{};
    for (final restaurant in restaurants) {
      counts.update(restaurant.city, (value) => value + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  void _openOwnerDashboard({String? city}) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => OwnerDashboardPage(initialCity: city)),
    );
  }

  Future<void> _enableNearbySearch() async {
    setState(() {
      _isLocatingNearby = true;
      _nearbyMessage = null;
    });
    try {
      final position = await _nearbyLocationService.determinePosition();
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _currentPosition = position;
        _isLocatingNearby = false;
        _nearbyMessage = loc?.translate('nearbyStatus');
      });
    } on AppException catch (error) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context);
      setState(() {
        _isLocatingNearby = false;
        _currentPosition = null;
        _nearbyMessage =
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
        _isLocatingNearby = false;
        _currentPosition = null;
        _nearbyMessage =
            loc?.translate(
              'locationDenied',
              args: {'error': appErrorMessage(error)},
            ) ??
            'Yer tapilmadi';
      });
    }
  }

  double? _distanceFor(Restaurant restaurant) {
    return _nearbyLocationService.distanceFor(
      _currentPosition,
      restaurant,
    );
  }

  String _formatDistance(double meters) {
    return _nearbyLocationService.formatDistance(meters);
  }

  Widget _buildNearbySection(
    BuildContext context,
    List<Restaurant> nearbyRestaurants,
  ) {
    final loc = AppLocalizations.of(context)!;
    if (nearbyRestaurants.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.small),
        child: Text(
          loc.translate('nearbyListEmpty'),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.small),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.translate('nearbyListTitle'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.small),
          Column(
            children: nearbyRestaurants.map((restaurant) {
              final distance = _distanceFor(restaurant);
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.storefront_outlined,
                  color: Color(0xFFE0B84F),
                ),
                title: Text(
                  restaurant.name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: const Color(0xFFF7EBCB),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  distance != null
                      ? _formatDistance(distance)
                      : loc.translate('mapNoCoordinates'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFFD1C19B),
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: Color(0xFFE2D7BA),
                ),
                onTap: () => _openRestaurantDetail(restaurant),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _openRestaurantDetail(Restaurant restaurant) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RestaurantDetailPage(restaurant: restaurant),
      ),
    );
  }

  Future<void> _shareRestaurantList(String title, List<Restaurant> restaurants) async {
    if (restaurants.isEmpty) return;
    final lines = <String>[
      title,
      '',
      ShareLinks.topList(),
      ...restaurants.take(5).toList().asMap().entries.map(
            (entry) => '${entry.key + 1}. ${entry.value.name} | ${entry.value.city} | ${entry.value.category}',
          ),
      '',
      'Garcon tətbiqində bax.',
    ];
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    await ref.read(growthStoreProvider).trackShare(shareType: 'Top list');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Top list mətni kopyalandı. Paylaşa bilərsən.')),
    );
  }

  Future<void> _shareCreatorList(SavedRestaurantList list) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            '${list.name}\n${list.description}\n${ShareLinks.savedList(list.id)}',
      ),
    );
    await ref.read(growthStoreProvider).trackShare(shareType: 'Creator list');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"${list.name}" listinin linki kopyalandı.')),
    );
  }

  Widget _buildAiSection(
    BuildContext context,
    List<RecommendedRestaurant> recommendations,
  ) {
    return HomeRecommendationCarouselSection(
      title: 'Recommended for you',
      subtitle: 'AI-picked restaurants based on your vibe and activity',
      eyebrow: '🔥',
      recommendations: recommendations,
      onTapRestaurant: _openRestaurantDetail,
      bottomSpacing: AppSpacing.large,
    );
  }

  Widget _buildTopTenSection(
    BuildContext context,
    List<Restaurant> restaurants,
  ) {
    final loc = AppLocalizations.of(context)!;
    return HomeTopTenSection(
      title: loc.translate('topTenTitle'),
      emptyRatingLabel: loc.translate('ratingNone'),
      restaurants: restaurants,
      onTapRestaurant: _openRestaurantDetail,
    );
  }

  Widget _buildTrendingReelsSection(
    BuildContext context,
    List<Restaurant> restaurants,
  ) {
    return HomeTrendingReelsSection(
      title: 'Trending Reels',
      subtitle: 'Visual-first picks people will want to open and share',
      restaurants: restaurants,
      onTapRestaurant: _openRestaurantDetail,
    );
  }

  Widget _buildCreatorListsSection(
    BuildContext context,
    List<SavedRestaurantList> lists,
  ) {
    return _CreatorListsSection(
      lists: lists,
      onOpenList: (list) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SharedSavedListPage(listId: list.id),
          ),
        );
      },
      onShareList: _shareCreatorList,
    );
  }

  Widget _buildRestaurantSection(
    BuildContext context, {
    required String titleKey,
    required String emoji,
    required List<Restaurant> restaurants,
    String? subtitle,
  }) {
    final loc = AppLocalizations.of(context)!;
    return HomeRestaurantCarouselSection(
      title: loc.translate(titleKey),
      eyebrow: emoji,
      subtitle: subtitle,
      restaurants: restaurants,
      onTapRestaurant: _openRestaurantDetail,
    );
  }

  List<Widget> _buildCityContentSlivers(
    BuildContext context,
    AppLocalizations loc,
    List<Restaurant> restaurants,
    Set<String> favoriteIds,
    String searchQuery,
    _HomeQuickFilter activeQuickFilter,
    GrowthProfile? growthProfile,
  ) {
    final derived = ref.watch(
      _cityListDerivedDataProvider(
        _CityListDerivedRequest(
          restaurants: restaurants,
          favoriteIds: favoriteIds,
          query: searchQuery,
          currentPosition: _currentPosition,
        ),
      ),
    );
    final explainedRecommendations = derived.explainedRecommendations;
    var trendingReels = derived.trendingReels;
    final topTen = derived.topTen;
    final creatorLists = ref.watch(creatorListsProvider).valueOrNull ?? const <SavedRestaurantList>[];
    final counts = derived.counts;
    var citiesToShow = derived.citiesToShow;
    var explainedRecommendationsToShow = explainedRecommendations;
    var topTenToShow = topTen;
    var popular = derived.popular;
    var trending = derived.trending;
    var topRated = derived.topRated;
    var newRestaurants = derived.newRestaurants;
    var fineDining = derived.fineDining;
    var smartFeed = _smartFeedRestaurantsForCityList(restaurants, growthProfile);
    final nearbyRestaurants = derived.nearbyRestaurants;
    List<Restaurant> sourceRestaurants = restaurants;
    String? filterEmptyMessage;

    switch (activeQuickFilter) {
      case _HomeQuickFilter.nearby:
        sourceRestaurants = nearbyRestaurants;
        explainedRecommendationsToShow = const [];
        topTenToShow = const [];
        popular = nearbyRestaurants;
        topRated = const [];
        newRestaurants = const [];
        fineDining = const [];
        trending = nearbyRestaurants;
        trendingReels = const [];
        smartFeed = const [];
        filterEmptyMessage = _currentPosition == null
            ? 'Nearby filter üçün əvvəlcə location aktiv edin.'
            : 'Yaxınlığınızda restoran tapılmadı.';
        break;
      case _HomeQuickFilter.topRated:
        sourceRestaurants = topRated;
        explainedRecommendationsToShow = const [];
        topTenToShow = const [];
        popular = const [];
        newRestaurants = const [];
        fineDining = const [];
        trending = const [];
        trendingReels = const [];
        smartFeed = const [];
        filterEmptyMessage = 'Top rated restoran tapılmadı.';
        break;
      case _HomeQuickFilter.newest:
        sourceRestaurants = newRestaurants;
        explainedRecommendationsToShow = const [];
        topTenToShow = const [];
        popular = const [];
        topRated = const [];
        fineDining = const [];
        trending = const [];
        trendingReels = const [];
        smartFeed = const [];
        filterEmptyMessage = 'Yeni restoran tapılmadı.';
        break;
      case _HomeQuickFilter.fineDining:
        sourceRestaurants = fineDining;
        popular = const [];
        topRated = const [];
        newRestaurants = const [];
        explainedRecommendationsToShow = const [];
        topTenToShow = const [];
        trending = const [];
        trendingReels = const [];
        smartFeed = const [];
        filterEmptyMessage = 'Fine dining restoran tapılmadı.';
        break;
      case _HomeQuickFilter.none:
        break;
    }

    final filteredCounts = _buildRestaurantCounts(sourceRestaurants);
    if (activeQuickFilter == _HomeQuickFilter.none) {
      citiesToShow = _filteredCities(sourceRestaurants, searchQuery);
    } else {
      final cityNames = sourceRestaurants.map((restaurant) => restaurant.city).toSet();
      citiesToShow = cities
          .where((city) => cityNames.contains(city.name))
          .where((city) {
            if (searchQuery.isEmpty) return true;
            final cityMatch = city.name.toLowerCase().contains(searchQuery);
            final districtMatch = city.districts.any(
              (district) => district.toLowerCase().contains(searchQuery),
            );
            return cityMatch || districtMatch;
          })
          .toList();
    }

    final cityCards = citiesToShow.map((city) {
      final count = (activeQuickFilter == _HomeQuickFilter.none
              ? counts
              : filteredCounts)[city.name] ??
          0;
      final previewRestaurants = sourceRestaurants
          .where((restaurant) => restaurant.city == city.name)
          .take(2)
          .toList();
      return DiscoveryCityCard(
        city: city,
        restaurantCount: count,
        previewRestaurants: previewRestaurants,
        onAddRestaurant: () => _openOwnerDashboard(city: city.name),
      );
    }).toList();
    final width = MediaQuery.sizeOf(context).width;
    final gridCount = width >= 1180 ? 3 : width >= 720 ? 2 : 1;

    final slivers = <Widget>[
      SliverToBoxAdapter(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF171717), Color(0xFF101010)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF5E4B29)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 18,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Browse by mood',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: const Color(0xFFF7EBCB),
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Quick entry points for the main menu',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFFD1C19B),
                    ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    CityListLuxuryFilterChip(
                      label: 'Nearby',
                      active: activeQuickFilter == _HomeQuickFilter.nearby,
                      onTap: () => _setQuickFilter(_HomeQuickFilter.nearby),
                    ),
                    const SizedBox(width: 10),
                    CityListLuxuryFilterChip(
                      label: 'Top Rated',
                      active: activeQuickFilter == _HomeQuickFilter.topRated,
                      onTap: () => _setQuickFilter(_HomeQuickFilter.topRated),
                    ),
                    const SizedBox(width: 10),
                    CityListLuxuryFilterChip(
                      label: 'New',
                      active: activeQuickFilter == _HomeQuickFilter.newest,
                      onTap: () => _setQuickFilter(_HomeQuickFilter.newest),
                    ),
                    const SizedBox(width: 10),
                    CityListLuxuryFilterChip(
                      label: 'Fine Dining',
                      active: activeQuickFilter == _HomeQuickFilter.fineDining,
                      onTap: () => _setQuickFilter(_HomeQuickFilter.fineDining),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SliverToBoxAdapter(
        child: SizedBox(height: AppSpacing.medium),
      ),
    ];

    if (_currentPosition != null) {
      slivers.add(
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildNearbySection(context, nearbyRestaurants),
              const SizedBox(height: AppSpacing.large),
            ],
          ),
        ),
      );
    }
    if (smartFeed.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: _buildRestaurantSection(
            context,
            titleKey: 'aiRecommendationTitle',
            emoji: '✨',
            subtitle: 'Seçdiyin maraqlara görə hazırlanıb',
            restaurants: smartFeed,
          ),
        ),
      );
    }
    if (creatorLists.isNotEmpty && activeQuickFilter == _HomeQuickFilter.none) {
      slivers.add(
        SliverToBoxAdapter(
          child: _buildCreatorListsSection(context, creatorLists),
        ),
      );
    }
    if (trendingReels.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: _buildTrendingReelsSection(context, trendingReels),
        ),
      );
    }
    if (explainedRecommendationsToShow.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: _buildAiSection(context, explainedRecommendationsToShow),
        ),
      );
    }
    if (topTenToShow.isNotEmpty) {
      slivers.add(SliverToBoxAdapter(child: _buildTopTenSection(context, topTenToShow)));
    }
    if (trending.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: _buildRestaurantSection(
            context,
            titleKey: 'popularSectionTitle',
            emoji: '📈',
            subtitle: 'Bu həftə trenddə olan restoranlar',
            restaurants: trending,
          ),
        ),
      );
    }
    final campaignCards = _campaignCardsForCityList(restaurants);
    if (campaignCards.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: _CampaignHighlightsSection(
            items: campaignCards,
            onTapRestaurant: _openRestaurantDetail,
          ),
        ),
      );
    }
    if (popular.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: _buildRestaurantSection(
            context,
            titleKey: 'popularSectionTitle',
            emoji: '🔥',
            restaurants: popular,
          ),
        ),
      );
    }
    if (topRated.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: _buildRestaurantSection(
            context,
            titleKey: 'topRatedSectionTitle',
            emoji: '⭐',
            restaurants: topRated,
          ),
        ),
      );
    }
    if (newRestaurants.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: _buildRestaurantSection(
            context,
            titleKey: 'newRestaurantsSectionTitle',
            emoji: '🆕',
            restaurants: newRestaurants,
          ),
        ),
      );
    }
    if (fineDining.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: _buildRestaurantSection(
            context,
            titleKey: 'popularSectionTitle',
            emoji: '🍽️',
            restaurants: fineDining,
          ),
        ),
      );
    }
    if (citiesToShow.isEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            child: CityListSearchEmptyCard(
              title: AppLocalizations.of(context)!.translate('cityNotFound'),
              message: filterEmptyMessage ?? loc.translate('citySearchEmpty'),
            ),
          ),
        ),
      );
    } else {
      if (popular.isNotEmpty ||
          topRated.isNotEmpty ||
          newRestaurants.isNotEmpty ||
          fineDining.isNotEmpty) {
        slivers.add(const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.large)));
      }
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          sliver: SliverGrid(
            delegate: SliverChildListDelegate(cityCards),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: gridCount,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              mainAxisExtent: gridCount == 1 ? 360 : 390,
            ),
          ),
        ),
      );
    }
    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.medium)));

    return slivers;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final restaurantsAsync = ref.watch(restaurantsProvider);
    final favoritesAsync = ref.watch(favoritesControllerProvider);
    final paymentHistory = ref.watch(paymentHistoryProvider);
    final searchQuery = ref.watch(_cityListSearchQueryProvider);
    final quickFilter = ref.watch(_cityListQuickFilterProvider);
    final growthProfileAsync = ref.watch(growthProfileProvider);
    final favoriteIds = favoritesAsync.valueOrNull ?? const <String>{};
    final isCompact = MediaQuery.sizeOf(context).width < 560;
    final activeOrderCount = paymentHistory.maybeWhen(
      data: (payments) => payments
          .where(
            (payment) =>
                payment.type == 'food_order' &&
                payment.status != 'failed' &&
                payment.status != 'canceled',
          )
          .length,
      orElse: () => 0,
    );
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0E),
      appBar: AppBar(
        title: Text(
          loc.translate('citiesAndDistrictsTitle'),
          style: const TextStyle(
            color: Color(0xFFF6E7BE),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        iconTheme: const IconThemeData(color: Color(0xFFE0B84F)),
      ),
      drawer: const HomeAppDrawer(),
      body: PremiumScaffoldBackground(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.medium),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  _CityHeroSection(
                    isCompact: isCompact,
                    searchController: _searchController,
                    isListeningSearch: _isListeningSearch,
                    onToggleVoiceSearch: _toggleVoiceSearch,
                    searchHintText: loc.translate('citiesSearchHint'),
                    listeningTooltip: loc.translate('voiceSearchListening'),
                    stoppedTooltip: loc.translate('voiceSearchStopped'),
                    introBody: loc.translate('cityIntroBody'),
                  ),
                  const SizedBox(height: AppSpacing.small),
                  if (_voiceStatusMessage != null || _isListeningSearch)
                    _CityVoiceStatus(
                      isListeningSearch: _isListeningSearch,
                      message:
                          _voiceStatusMessage ?? loc.translate('voiceSearchListening'),
                    ),
                  if (_voiceStatusMessage != null || _isListeningSearch)
                    const SizedBox(height: AppSpacing.small),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.near_me),
                            label: Text(loc.translate('nearbyListButton')),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: AppDesignSystem.primary,
                              foregroundColor: AppDesignSystem.neutral,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              elevation: 0,
                            ),
                            onPressed: _isLocatingNearby ? null : _enableNearbySearch,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.share_outlined),
                            label: const Text('Top listi paylaş'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: AppDesignSystem.surface,
                              side: const BorderSide(color: AppDesignSystem.borderSoft),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              elevation: 0,
                            ),
                            onPressed: restaurantsAsync.maybeWhen(
                              data: (restaurants) => () => _shareRestaurantList(
                                'Garcon top list',
                                _topTenRestaurantsForCityList(restaurants),
                              ),
                              orElse: () => null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isLocatingNearby)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppSpacing.medium),
                      child: LinearProgressIndicator(),
                    ),
                  if (_nearbyMessage != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
                      child: Text(
                        _nearbyMessage!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppDesignSystem.textSoft,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.small),
                  _CityOwnerCallout(
                    isCompact: isCompact,
                    title: loc.translate('cityIntroTitle'),
                    body: loc.translate('cityIntroBody'),
                    buttonLabel: loc.translate('ownerLabel'),
                    onPressed: () => _openOwnerDashboard(),
                  ),
                ],
              ),
            ),
            ...restaurantsAsync.when(
              loading: () => <Widget>[
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.large),
                    child: _CityDiscoverySkeleton(),
                  ),
                ),
              ],
              error: (error, _) => <Widget>[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Text(
                        loc.translate('aiRecommendationTitle'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: const Color(0xFFE0B84F),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ),
                ),
              ],
              data: (restaurants) => _buildCityContentSlivers(
                context,
                loc,
                restaurants,
                favoriteIds,
                searchQuery,
                quickFilter,
                growthProfileAsync.valueOrNull,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 74,
        backgroundColor: const Color(0xFF141414),
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0x26E0B84F),
        selectedIndex: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) {
          if (index == 1) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MyOrdersPage()),
            );
          }
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: activeOrderCount,
              isLabelVisible: activeOrderCount > 0,
              child: const Icon(Icons.receipt_long_outlined),
            ),
            selectedIcon: Badge.count(
              count: activeOrderCount,
              isLabelVisible: activeOrderCount > 0,
              child: const Icon(Icons.receipt_long_rounded),
            ),
            label: 'Orders',
          ),
        ],
      ),
    );
  }

}

class _CityListDerivedRequest {
  const _CityListDerivedRequest({
    required this.restaurants,
    required this.favoriteIds,
    required this.query,
    required this.currentPosition,
  });

  final List<Restaurant> restaurants;
  final Set<String> favoriteIds;
  final String query;
  final Position? currentPosition;

  double? get latitude => currentPosition?.latitude;
  double? get longitude => currentPosition?.longitude;

  @override
  bool operator ==(Object other) {
    return other is _CityListDerivedRequest &&
        identical(other.restaurants, restaurants) &&
        setEquals(other.favoriteIds, favoriteIds) &&
        other.query == query &&
        other.latitude == latitude &&
        other.longitude == longitude;
  }

  @override
  int get hashCode => Object.hash(
    identityHashCode(restaurants),
    Object.hashAll(favoriteIds),
    query,
    latitude,
    longitude,
  );
}

List<City> _filteredCitiesForCityList(List<Restaurant> restaurants, String query) {
  if (query.isEmpty) return cities;
  final restaurantMatches = restaurants
      .where((restaurant) => restaurant.name.toLowerCase().contains(query))
      .map((restaurant) => restaurant.city)
      .toSet();
  return cities.where((city) {
    final cityMatch = city.name.toLowerCase().contains(query);
    final districtMatch = city.districts.any(
      (district) => district.toLowerCase().contains(query),
    );
    final restaurantNameMatch = restaurantMatches.contains(city.name);
    return cityMatch || districtMatch || restaurantNameMatch;
  }).toList();
}

Map<String, int> _buildRestaurantCountsForCityList(List<Restaurant> restaurants) {
  final counts = <String, int>{};
  for (final restaurant in restaurants) {
    counts.update(restaurant.city, (value) => value + 1, ifAbsent: () => 1);
  }
  return counts;
}


List<Restaurant> _trendingRestaurantsForCityList(
  List<Restaurant> restaurants, {
  int limit = 5,
}) {
  final copy = List<Restaurant>.from(restaurants);
  copy.sort((a, b) {
    final trendB = _trendScoreForCityList(b);
    final trendA = _trendScoreForCityList(a);
    return trendB.compareTo(trendA);
  });
  return copy.take(limit).toList();
}

int _trendScoreForCityList(Restaurant restaurant) {
  final campaignBoost = restaurant.campaigns.isEmpty ? 0 : 20;
  final sponsoredBoost = restaurant.isSponsored ? 30 : 0;
  return sponsoredBoost +
      campaignBoost +
      (restaurant.reviewCount * 2) +
      (restaurant.averageRating * 10).round();
}

List<Restaurant> _smartFeedRestaurantsForCityList(
  List<Restaurant> restaurants,
  GrowthProfile? profile, {
  int limit = 5,
}) {
  if (profile == null) return const <Restaurant>[];
  final interests = profile.interests.map((item) => item.toLowerCase()).toList();
  if (interests.isEmpty && profile.preferredCity.isEmpty) {
    return const <Restaurant>[];
  }
  final nowHour = DateTime.now().hour;
  final scored = restaurants.map((restaurant) {
    var score = 0;
    if (profile.preferredCity.isNotEmpty && restaurant.city == profile.preferredCity) {
      score += 30;
    }
    final category = restaurant.category.toLowerCase();
    final environment = restaurant.environment.toLowerCase();
    if (interests.any((item) => category.contains(item) || environment.contains(item))) {
      score += 25;
    }
    if (interests.contains('endirim') && restaurant.campaigns.isNotEmpty) {
      score += 20;
    }
    if (interests.contains('ailə') && environment.contains('ail')) {
      score += 15;
    }
    if (interests.contains('romantik') && environment.contains('rom')) {
      score += 15;
    }
    if (interests.contains('canlı musiqi') && restaurant.hasLiveMusic) {
      score += 12;
    }
    if (interests.contains('fine dining') && (category.contains('fine') || environment.contains('fine'))) {
      score += 18;
    }
    if (interests.contains('brunch') && nowHour < 15) {
      score += 8;
    }
    if (restaurant.isOpen && nowHour >= 18) {
      score += 10;
    }
    score += (restaurant.averageRating * 4).round();
    score += restaurant.reviewCount;
    return (restaurant: restaurant, score: score);
  }).where((item) => item.score > 0).toList();
  scored.sort((a, b) => b.score.compareTo(a.score));
  return scored.map((item) => item.restaurant).take(limit).toList();
}
List<Restaurant> _popularRestaurantsForCityList(
  List<Restaurant> restaurants, {
  int limit = 5,
}) {
  final copy = List<Restaurant>.from(restaurants);
  copy.sort((a, b) {
    final sponsorship =
        _sponsorshipWeightForCityList(b).compareTo(_sponsorshipWeightForCityList(a));
    if (sponsorship != 0) return sponsorship;
    return b.reviewCount.compareTo(a.reviewCount);
  });
  return copy.take(limit).toList();
}

List<Restaurant> _topRatedRestaurantsForCityList(
  List<Restaurant> restaurants, {
  int limit = 5,
}) {
  final copy = List<Restaurant>.from(restaurants);
  copy.sort((a, b) {
    final sponsorship =
        _sponsorshipWeightForCityList(b).compareTo(_sponsorshipWeightForCityList(a));
    if (sponsorship != 0) return sponsorship;
    final ratingComparison = b.rating.compareTo(a.rating);
    if (ratingComparison != 0) return ratingComparison;
    return b.reviewCount.compareTo(a.reviewCount);
  });
  return copy.take(limit).toList();
}

List<Restaurant> _newRestaurantsForCityList(
  List<Restaurant> restaurants, {
  int limit = 5,
}) {
  final copy = List<Restaurant>.from(restaurants);
  copy.sort((a, b) {
    final sponsorship =
        _sponsorshipWeightForCityList(b).compareTo(_sponsorshipWeightForCityList(a));
    if (sponsorship != 0) return sponsorship;
    return _latestReviewDateForCityList(b).compareTo(_latestReviewDateForCityList(a));
  });
  return copy.take(limit).toList();
}

List<Restaurant> _topTenRestaurantsForCityList(List<Restaurant> restaurants) {
  final copy = List<Restaurant>.from(restaurants);
  copy.sort((a, b) {
    final sponsorship =
        _sponsorshipWeightForCityList(b).compareTo(_sponsorshipWeightForCityList(a));
    if (sponsorship != 0) return sponsorship;
    final ratingComparison = b.rating.compareTo(a.rating);
    if (ratingComparison != 0) return ratingComparison;
    return b.reviewCount.compareTo(a.reviewCount);
  });
  return copy.take(10).toList();
}

DateTime _latestReviewDateForCityList(Restaurant restaurant) {
  if (restaurant.reviews.isEmpty) {
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
  return restaurant.reviews
      .map((review) => review.createdAt)
      .reduce((value, element) => element.isAfter(value) ? element : value);
}

int _sponsorshipWeightForCityList(Restaurant restaurant) {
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

List<Restaurant> _nearbyRestaurantsForCityList(
  List<Restaurant> restaurants,
  Position? currentPosition,
) {
  const nearbyLocationService = NearbyLocationService();
  return nearbyLocationService.nearbyRestaurants(restaurants, currentPosition);
}

enum _HomeQuickFilter { none, nearby, topRated, newest, fineDining }

class _CitySearchField extends StatelessWidget {
  const _CitySearchField({
    required this.controller,
    required this.isListeningSearch,
    required this.onToggleVoiceSearch,
    required this.hintText,
    required this.listeningTooltip,
    required this.stoppedTooltip,
  });

  final TextEditingController controller;
  final bool isListeningSearch;
  final VoidCallback onToggleVoiceSearch;
  final String hintText;
  final String listeningTooltip;
  final String stoppedTooltip;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: AppDesignSystem.surface,
        prefixIcon: const Icon(
          Icons.search,
          color: AppDesignSystem.primary,
        ),
        suffixIcon: IconButton(
          tooltip: isListeningSearch ? stoppedTooltip : listeningTooltip,
          onPressed: onToggleVoiceSearch,
          icon: Icon(
            isListeningSearch ? Icons.mic : Icons.mic_none,
            color: isListeningSearch
                ? AppDesignSystem.primary
                : AppDesignSystem.textSoft,
          ),
        ),
        hintStyle: const TextStyle(color: AppDesignSystem.textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
          borderSide: BorderSide(color: AppDesignSystem.borderSoft),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
          borderSide: BorderSide(color: AppDesignSystem.primary, width: 1.2),
        ),
      ),
    );
  }
}

class _CityHeroSection extends StatelessWidget {
  const _CityHeroSection({
    required this.isCompact,
    required this.searchController,
    required this.isListeningSearch,
    required this.onToggleVoiceSearch,
    required this.searchHintText,
    required this.listeningTooltip,
    required this.stoppedTooltip,
    required this.introBody,
  });

  final bool isCompact;
  final TextEditingController searchController;
  final bool isListeningSearch;
  final VoidCallback onToggleVoiceSearch;
  final String searchHintText;
  final String listeningTooltip;
  final String stoppedTooltip;
  final String introBody;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF182236), AppDesignSystem.surface],
          ),
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: AppDesignSystem.borderSoft),
          boxShadow: const [
            BoxShadow(
              color: AppDesignSystem.shadowSoft,
              blurRadius: 30,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(isCompact ? 18 : 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _HeroLabel(label: 'Curated dining'),
                        const SizedBox(height: 12),
                        Text(
                          'Garcon',
                          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            color: AppDesignSystem.primary,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Flavours inspired by the city and the season.',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          introBody,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppDesignSystem.textSoft,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  const _HeroPlateArt(),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: AppDesignSystem.shadowLight,
                      blurRadius: 16,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: _CitySearchField(
                  controller: searchController,
                  isListeningSearch: isListeningSearch,
                  onToggleVoiceSearch: onToggleVoiceSearch,
                  hintText: searchHintText,
                  listeningTooltip: listeningTooltip,
                  stoppedTooltip: stoppedTooltip,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: const [
                  _HeroStatTile(
                    value: 'Featured',
                    label: 'Chef picks',
                    icon: Icons.storefront_outlined,
                  ),
                  _HeroStatTile(
                    value: 'Tasting',
                    label: 'New menus',
                    icon: Icons.star_outline_rounded,
                  ),
                  _HeroStatTile(
                    value: 'Reserve',
                    label: 'In seconds',
                    icon: Icons.tune_rounded,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CityVoiceStatus extends StatelessWidget {
  const _CityVoiceStatus({
    required this.isListeningSearch,
    required this.message,
  });

  final bool isListeningSearch;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppDesignSystem.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppDesignSystem.borderSoft),
        ),
        child: Row(
          children: [
            Icon(
              isListeningSearch ? Icons.graphic_eq : Icons.info_outline,
              size: 18,
              color: isListeningSearch
                  ? AppDesignSystem.primary
                  : AppDesignSystem.textSoft,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isListeningSearch
                      ? AppDesignSystem.primary
                      : AppDesignSystem.textSoft,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CityOwnerCallout extends StatelessWidget {
  const _CityOwnerCallout({
    required this.isCompact,
    required this.title,
    required this.body,
    required this.buttonLabel,
    required this.onPressed,
  });

  final bool isCompact;
  final String title;
  final String body;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppDesignSystem.surface, AppDesignSystem.surfaceMuted],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppDesignSystem.borderSoft),
          boxShadow: const [
            BoxShadow(
              color: AppDesignSystem.shadowSoft,
              blurRadius: 18,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: isCompact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _OwnerCalloutBadge(),
                  const SizedBox(height: 12),
                  _OwnerCalloutText(title: title, body: body),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: _OwnerCalloutButton(
                      label: buttonLabel,
                      onPressed: onPressed,
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  const _OwnerCalloutBadge(),
                  const SizedBox(width: 14),
                  Expanded(child: _OwnerCalloutText(title: title, body: body)),
                  const SizedBox(width: 12),
                  _OwnerCalloutButton(label: buttonLabel, onPressed: onPressed),
                ],
              ),
      ),
    );
  }
}

class _OwnerCalloutBadge extends StatelessWidget {
  const _OwnerCalloutBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: AppDesignSystem.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Icon(Icons.public, color: AppDesignSystem.neutral),
    );
  }
}

class _OwnerCalloutText extends StatelessWidget {
  const _OwnerCalloutText({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppDesignSystem.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          body,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppDesignSystem.textSoft,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _OwnerCalloutButton extends StatelessWidget {
  const _OwnerCalloutButton({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: AppDesignSystem.primary,
        foregroundColor: AppDesignSystem.neutral,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        elevation: 0,
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

class _HeroLabel extends StatelessWidget {
  const _HeroLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppDesignSystem.primary.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppDesignSystem.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppDesignSystem.primary,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _HeroPlateArt extends StatelessWidget {
  const _HeroPlateArt();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 124,
      height: 150,
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceMuted,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFF5E4B29)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -14,
            top: -14,
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppDesignSystem.primary.withValues(alpha: 0.12),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFCE6B5), Color(0xFFF39A17)],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33F39A17),
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.restaurant_menu_rounded,
                color: Color(0xFF151515),
                size: 34,
              ),
            ),
          ),
          const Positioned(
            left: 14,
            bottom: 14,
            child: _HeroPlateCaption(),
          ),
        ],
      ),
    );
  }
}

class _HeroPlateCaption extends StatelessWidget {
  const _HeroPlateCaption();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Chef note',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppDesignSystem.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Daily menu',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _HeroStatTile extends StatelessWidget {
  const _HeroStatTile({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceMuted,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppDesignSystem.primary),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppDesignSystem.textSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _CityDiscoverySkeleton extends StatelessWidget {
  const _CityDiscoverySkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        ShimmerLoading(height: 180, borderRadius: BorderRadius.all(Radius.circular(28))),
        SizedBox(height: 18),
        ShimmerLoading(height: 120, borderRadius: BorderRadius.all(Radius.circular(24))),
        SizedBox(height: 14),
        ShimmerLoading(height: 120, borderRadius: BorderRadius.all(Radius.circular(24))),
      ],
    );
  }
}

class _CityListDerivedData {
  const _CityListDerivedData({
    required this.restaurants,
    required this.favoriteIds,
    required this.query,
    required this.latitude,
    required this.longitude,
    required this.recommendations,
    required this.explainedRecommendations,
    required this.trendingReels,
    required this.topTen,
    required this.counts,
    required this.citiesToShow,
    required this.popular,
    required this.trending,
    required this.topRated,
    required this.newRestaurants,
    required this.fineDining,
    required this.nearbyRestaurants,
  });

  final List<Restaurant> restaurants;
  final Set<String> favoriteIds;
  final String query;
  final double? latitude;
  final double? longitude;
  final List<Restaurant> recommendations;
  final List<RecommendedRestaurant> explainedRecommendations;
  final List<Restaurant> trendingReels;
  final List<Restaurant> topTen;
  final Map<String, int> counts;
  final List<City> citiesToShow;
  final List<Restaurant> popular;
  final List<Restaurant> trending;
  final List<Restaurant> topRated;
  final List<Restaurant> newRestaurants;
  final List<Restaurant> fineDining;
  final List<Restaurant> nearbyRestaurants;
}

List<_CampaignHighlightItem> _campaignCardsForCityList(
  List<Restaurant> restaurants, {
  int limit = 6,
}) {
  final cards = <_CampaignHighlightItem>[];
  for (final restaurant in restaurants) {
    for (final campaign in restaurant.campaigns) {
      cards.add(
        _CampaignHighlightItem(
          restaurant: restaurant,
          title: campaign.title,
          description: campaign.description,
          discountPercent: campaign.discountPercent,
          isHappyHour: campaign.isHappyHour,
        ),
      );
    }
  }
  cards.sort((a, b) {
    final discountCompare = (b.discountPercent ?? 0).compareTo(a.discountPercent ?? 0);
    if (discountCompare != 0) return discountCompare;
    return b.restaurant.reviewCount.compareTo(a.restaurant.reviewCount);
  });
  return cards.take(limit).toList();
}

List<Restaurant> _trendingReelsForCityList(
  List<Restaurant> restaurants, {
  int limit = 8,
}) {
  final candidates = restaurants.where((restaurant) {
    final hasVisualMedia = restaurant.images.isNotEmpty;
    final social = '${restaurant.instagram} ${restaurant.website}'.toLowerCase();
    final hasVideoSignal =
        social.contains('reel') ||
        social.contains('instagram') ||
        social.contains('tiktok') ||
        social.contains('youtube') ||
        social.contains('shorts') ||
        social.contains('video');
    return hasVisualMedia || hasVideoSignal;
  }).toList();

  candidates.sort((a, b) {
    final aScore =
        (a.isSponsored ? 20 : 0) +
        (a.campaigns.isNotEmpty ? 16 : 0) +
        (a.hasLiveMusic ? 12 : 0) +
        a.reviewCount +
        (a.averageRating * 10).round();
    final bScore =
        (b.isSponsored ? 20 : 0) +
        (b.campaigns.isNotEmpty ? 16 : 0) +
        (b.hasLiveMusic ? 12 : 0) +
        b.reviewCount +
        (b.averageRating * 10).round();
    return bScore.compareTo(aScore);
  });

  return candidates.take(limit).toList();
}

class _CreatorListsSection extends StatelessWidget {
  const _CreatorListsSection({
    required this.lists,
    required this.onOpenList,
    required this.onShareList,
  });

  final List<SavedRestaurantList> lists;
  final ValueChanged<SavedRestaurantList> onOpenList;
  final Future<void> Function(SavedRestaurantList list) onShareList;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: CityListSectionHeader(
            eyebrow: 'Creators',
            title: 'Creator picks',
            subtitle: 'Influencer ve food creator kolleksiyalari',
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        SizedBox(
          height: 238,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            itemCount: lists.length,
            separatorBuilder: (context, index) => const SizedBox(width: AppSpacing.small),
            itemBuilder: (context, index) {
              final list = lists[index];
              return _CreatorListCard(
                list: list,
                onOpen: () => onOpenList(list),
                onShare: () => onShareList(list),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.large),
      ],
    );
  }
}

class _CreatorListCard extends StatelessWidget {
  const _CreatorListCard({
    required this.list,
    required this.onOpen,
    required this.onShare,
  });

  final SavedRestaurantList list;
  final VoidCallback onOpen;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onOpen,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1A160F), Color(0xFF121214)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFF5E4B29)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 18,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0B84F),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Creator list',
                        style: TextStyle(
                          color: Color(0xFF151515),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: onShare,
                      icon: const Icon(
                        Icons.ios_share_outlined,
                        color: AppDesignSystem.primary,
                      ),
                      tooltip: 'Paylaş',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  list.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFFF7EBCB),
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  list.curatorName.isEmpty ? 'Garcon editorial' : list.curatorName,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: const Color(0xFFE0B84F),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  list.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFFD1C19B),
                    height: 1.4,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${list.restaurantIds.length} restoran',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_outward_rounded,
                      color: Color(0xFFE0B84F),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CampaignHighlightItem {
  const _CampaignHighlightItem({
    required this.restaurant,
    required this.title,
    required this.description,
    required this.discountPercent,
    required this.isHappyHour,
  });

  final Restaurant restaurant;
  final String title;
  final String description;
  final double? discountPercent;
  final bool isHappyHour;
}

class _CampaignHighlightsSection extends StatelessWidget {
  const _CampaignHighlightsSection({
    required this.items,
    required this.onTapRestaurant,
  });

  final List<_CampaignHighlightItem> items;
  final ValueChanged<Restaurant> onTapRestaurant;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final sectionHeight = (236.0 * textScale).clamp(236.0, 280.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: CityListSectionHeader(
            eyebrow: 'Campaigns',
            title: 'Aktiv kampaniyalar',
            subtitle: 'Endirim və xüsusi təkliflər burada toplanır',
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        SizedBox(
          height: sectionHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.small),
            itemBuilder: (context, index) {
              final item = items[index];
              return SizedBox(
                width: 320,
                child: InkWell(
                  borderRadius: BorderRadius.circular(26),
                  onTap: () => onTapRestaurant(item.restaurant),
                  child: Ink(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: const Color(0xFF2A2A2A)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFB800),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              item.discountPercent == null
                                  ? (item.isHappyHour ? 'Happy Hour' : 'Special Offer')
                                  : '${item.discountPercent!.toStringAsFixed(0)}% OFF',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF111111),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.restaurant.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: const Color(0xFFB8B8B8),
                                ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            item.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFEAEAEA),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.isHappyHour
                                ? '18:00 – 21:00'
                                : '${item.restaurant.city} • ${item.restaurant.category}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFF9E9E9E)),
                          ),
                          const Spacer(),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: () => onTapRestaurant(item.restaurant),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFFFB800),
                                foregroundColor: const Color(0xFF111111),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Claim',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.large),
      ],
    );
  }
}



