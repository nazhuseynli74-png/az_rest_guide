import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../app/app_providers.dart';
import '../../../data/ai_recommendation_service.dart';
import '../../../data/cities.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/restaurant.dart';

class AiChatPage extends ConsumerStatefulWidget {
  const AiChatPage({super.key});

  @override
  ConsumerState<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends ConsumerState<AiChatPage> {
  static final Map<String, String> _cityMatchers = _buildCityMatchers();
  static final Map<String, String> _districtMatchers = _buildDistrictMatchers();

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SpeechToText _speech = SpeechToText();
  final List<_ChatMessage> _messages = const [
    _ChatMessage(
      role: _ChatRole.assistant,
      text:
          'Yaz: "Gəncədə ən yaxşı restoran", "mənə yaxın kofe yeri", "endirim olan yerlər", "Nərimanovda ailə restoranı", "Molokan Bağ Restoranı haqqında məlumat".',
    ),
  ].toList();

  bool _isLoading = false;
  bool _isListening = false;
  List<Restaurant> _restaurants = const [];
  Set<String> _favorites = const {};
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _messages[0] = const _ChatMessage(
      role: _ChatRole.assistant,
      text:
          'Salam, xos gorduk! 🌟\nMen senin smart restoran beledciniem.\nIster yaxin mekanlar, ister premium restoranlar, isterse de suretli rezervasiya, hamsinda komek ederem.\n\nBu gun harada yemek isteyirsen?',
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadContext();
    });
  }

  Future<void> _loadContext() async {
    final restaurants = await ref.read(getRestaurantsUseCaseProvider).call();
    await ref.read(favoritesControllerProvider.notifier).load();
    final favorites =
        ref.read(favoritesControllerProvider).valueOrNull ?? const <String>{};
    final position = await _tryGetPosition();
    if (!mounted) return;
    setState(() {
      _restaurants = restaurants;
      _favorites = favorites;
      _currentPosition = position;
    });
  }

  Future<Position?> _tryGetPosition() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition();
    } catch (_) {
      return null;
    }
  }

  Future<void> _toggleVoice() async {
    if (_isListening) {
      await _speech.stop();
      if (!mounted) return;
      setState(() => _isListening = false);
      return;
    }
    final available = await _speech.initialize(
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _isListening = false);
      },
    );
    if (!available) return;
    setState(() => _isListening = true);
    await _speech.listen(
      listenOptions: SpeechListenOptions(listenMode: ListenMode.search),
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _controller.text = result.recognizedWords;
          _controller.selection = TextSelection.fromPosition(
            TextPosition(offset: _controller.text.length),
          );
        });
      },
    );
  }

  Future<void> _sendPrompt() async {
    final prompt = _controller.text.trim();
    if (prompt.isEmpty) return;
    setState(() {
      _messages.add(_ChatMessage(role: _ChatRole.user, text: prompt));
      _controller.clear();
      _isLoading = true;
    });
    _scrollToBottom();

    final finalResponse = _buildResponse(prompt);
    if (!mounted) return;
    setState(() {
      _messages.add(
        _ChatMessage(
          role: _ChatRole.assistant,
          text: finalResponse.message,
          restaurants: finalResponse.restaurants,
        ),
      );
      _isLoading = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  _ChatResponse _buildResponse(String prompt) {
    if (_restaurants.isEmpty) {
      return const _ChatResponse(
        message: 'Restoran məlumatı hələ yüklənməyib.',
        restaurants: [],
      );
    }

    final prefs = _extractPreferences(prompt);
    final normalized = _normalize(prompt);
    final matchedRestaurant = _findRestaurantByPrompt(normalized);

    if (_isGreetingPrompt(normalized)) {
      return const _ChatResponse(
        message:
            'Salam. Restoran, kafe, qiymet, parking, kampaniya ve rezervasiya haqqinda sorusa bilersen.',
        restaurants: [],
      );
    }
    if (_isNearbyPrompt(normalized)) {
      return _buildNearbyResponse(prefs);
    }
    if (_isCampaignPrompt(normalized)) {
      return _buildCampaignResponse(prefs);
    }
    if (_isMenuPrompt(normalized) && matchedRestaurant != null) {
      return _buildMenuResponse(matchedRestaurant, normalized);
    }
    if (_isFaqPrompt(normalized)) {
      if (matchedRestaurant != null) {
        return _buildFaqResponse(matchedRestaurant, normalized);
      }
      return _buildFaqDiscoveryResponse(prompt, prefs);
    }
    if (_isReviewPrompt(normalized) && matchedRestaurant != null) {
      return _buildReviewSummaryResponse(matchedRestaurant);
    }
    if (_isPlanPrompt(normalized)) {
      return _buildPlanResponse(prefs);
    }
    if (_isTastePrompt(normalized)) {
      return _buildTasteResponse();
    }
    if (_isReservationPrompt(normalized)) {
      return _buildReservationResponse(prompt, prefs, matchedRestaurant);
    }
    return _buildRecommendationResponse(prompt, prefs, matchedRestaurant);
  }

  _ChatResponse _buildRecommendationResponse(
    String prompt,
    _ChatPreferences prefs,
    Restaurant? matchedRestaurant,
  ) {
    final normalized = _normalize(prompt);
    final tokens = _tokenize(prompt);
    final cityNormalized = prefs.city == null ? null : _normalize(prefs.city!);
    final districtNormalized =
        prefs.district == null ? null : _normalize(prefs.district!);
    final cityScoped = prefs.city == null
        ? _restaurants
        : _restaurants
            .where((restaurant) => _normalize(restaurant.city) == cityNormalized)
            .toList();
    final districtScoped = prefs.district == null
        ? cityScoped
        : cityScoped
            .where(
              (restaurant) =>
                  _normalize(restaurant.district).contains(districtNormalized!),
            )
            .toList();

    if (prefs.city != null && cityScoped.isEmpty) {
      return _ChatResponse(
        message: '${prefs.city} ucun restoran melumati tapmadim.',
        restaurants: const [],
      );
    }

    if (prefs.district != null && districtScoped.isEmpty) {
      return _ChatResponse(
        message:
            '${prefs.district}${prefs.city != null ? ', ${prefs.city}' : ''} ucun uygun restoran tapmadim.',
        restaurants: const [],
      );
    }

    var filtered = _restaurants.where((restaurant) {
      if (prefs.city != null &&
          _normalize(restaurant.city) != _normalize(prefs.city!)) {
        return false;
      }
      if (prefs.district != null &&
          !_normalize(restaurant.district).contains(_normalize(prefs.district!))) {
        return false;
      }
      if (prefs.requireLiveMusic && !restaurant.hasLiveMusic) return false;
      if (prefs.requireOutdoor && !restaurant.isOutdoor) return false;
      if (prefs.requireOpenNow && !restaurant.isOpen) return false;
      if (prefs.requireFamily &&
          !_normalize(restaurant.environment).contains('ail')) {
        return false;
      }
      if (prefs.requireRomantic &&
          !_restaurantHaystack(restaurant).contains('fine') &&
          !_restaurantHaystack(restaurant).contains('romantik')) {
        return false;
      }
      if (prefs.requireLuxury && restaurant.rating < 4.2) {
        return false;
      }
      if (prefs.maxPrice != null &&
          _pricePoint(restaurant.priceRange) > prefs.maxPrice!) {
        return false;
      }
      if (prefs.minRating != null && restaurant.rating < prefs.minRating!) {
        return false;
      }
      if (prefs.categoryKeyword != null &&
          !_normalize(restaurant.category).contains(prefs.categoryKeyword!)) {
        return false;
      }
      return true;
    }).toList();

    if (matchedRestaurant != null) {
      filtered = [matchedRestaurant];
    } else if (filtered.isEmpty) {
      final fallbackPool = districtScoped;
      filtered = fallbackPool
          .where(
            (restaurant) =>
                _keywordScore(tokens, _restaurantHaystack(restaurant)) > 0,
          )
          .toList();
    }
    if (filtered.isEmpty) {
      filtered = districtScoped;
    }
    if (filtered.isEmpty) {
      return _ChatResponse(
        message:
            prefs.city != null
                ? '${prefs.city} ucun bu sorğuya uyğun restoran tapmadim.'
                : 'Bu sorğuya uyğun restoran tapmadim.',
        restaurants: const [],
      );
    }

    final scored = filtered.map((restaurant) {
      var score = restaurant.rating * 10 + restaurant.reviewCount.toDouble();
      if (_favorites.contains(restaurant.id)) score += 12;
      score += _keywordScore(tokens, _restaurantHaystack(restaurant)) * 6;
      if (_restaurantHaystack(restaurant).contains(normalized) &&
          normalized.length > 3) {
        score += 18;
      }
      if (prefs.requireLiveMusic && restaurant.hasLiveMusic) score += 8;
      if (prefs.requireOutdoor && restaurant.isOutdoor) score += 8;
      if (prefs.requireRomantic) score += _pricePoint(restaurant.priceRange) / 4;
      if (prefs.requireLuxury) score += restaurant.rating * 3;
      if (prefs.requireComfort) score += 6;
      if (_isBestPrompt(normalized)) score += restaurant.rating * 4;
      if (prefs.city != null &&
          _normalize(restaurant.city) == _normalize(prefs.city!)) {
        score += 10;
      }
      if (prefs.district != null &&
          _normalize(restaurant.district).contains(_normalize(prefs.district!))) {
        score += 10;
      }
      if (prefs.requireFamily &&
          _normalize(restaurant.environment).contains('ail')) {
        score += 8;
      }
      if (prefs.maxPrice != null &&
          _pricePoint(restaurant.priceRange) <= prefs.maxPrice!) {
        score += 6;
      }
      return MapEntry(restaurant, score);
    }).toList()..sort((a, b) => b.value.compareTo(a.value));

    final picks = ref.read(recommendationServiceProvider).recommend(
      restaurants: scored.map((entry) => entry.key).toList(),
      favoriteIds: _favorites,
      currentPosition: _currentPosition,
      context: RecommendationContext(
        city: prefs.city,
        preferredCategories: {
          if (prefs.categoryKeyword != null) _normalize(prefs.categoryKeyword!),
        },
      ),
      limit: matchedRestaurant != null ? 1 : (_isBestPrompt(normalized) ? 3 : 3),
    );

    final lines = picks.map((restaurant) {
      final reasons = _buildReasonLabels(restaurant, prefs);
      if (restaurant.hasLiveMusic) reasons.add('canlı musiqi');
      if (restaurant.isOutdoor) reasons.add('açıq hava');
      if (restaurant.isOpen) reasons.add('indi açıqdır');
      final distance = _distanceKm(restaurant);
      if (distance != null && _isNearbyPrompt(normalized)) {
        reasons.add('${distance.toStringAsFixed(1)} km');
      }
      return '${restaurant.name}: ${reasons.join(', ')}';
    }).join('\n');

    final intro = picks.length == 1
        ? 'Bu sorgu ucun en uygun secim:'
        : _isBestPrompt(normalized)
            ? 'Top 3 secim:'
            : 'Sorguna uygun variantlar:';
    return _ChatResponse(
      message: '$intro\n$lines',
      restaurants: picks,
    );

    /*
    return _ChatResponse(
      message: picks.length == 1
          ? 'Bu sorğu üçün ən uyğun seçim:\n$lines'
          : 'Sorğuna uyğun variantlar:\n$lines',
      restaurants: picks,
    );
    */
  }

  _ChatResponse _buildNearbyResponse(_ChatPreferences prefs) {
    if (_currentPosition == null) {
      return const _ChatResponse(
        message: 'Yaxın restoran üçün lokasiya icazəsi lazımdır.',
        restaurants: [],
      );
    }
    final nearby = _restaurants.where((restaurant) {
      if (restaurant.latitude == null || restaurant.longitude == null) {
        return false;
      }
      if (prefs.categoryKeyword != null &&
          !_normalize(restaurant.category).contains(prefs.categoryKeyword!)) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => (_distanceKm(a) ?? 9999).compareTo(_distanceKm(b) ?? 9999));
    final picks = nearby.take(3).toList();
    final lines = picks
        .map(
          (restaurant) =>
              '${restaurant.name}: ${restaurant.district}, ${(_distanceKm(restaurant) ?? 0).toStringAsFixed(1)} km',
        )
        .join('\n');
    return _ChatResponse(
      message: picks.isEmpty
          ? 'Yaxınlıqda uyğun məkan tapmadım.'
          : 'Sənə yaxın məkanlar:\n$lines',
      restaurants: picks,
    );
  }

  _ChatResponse _buildTasteResponse() {
    final favoriteRestaurants = _restaurants
        .where((restaurant) => _favorites.contains(restaurant.id))
        .toList();
    final categoryCounts = <String, int>{};
    final cityCounts = <String, int>{};
    for (final restaurant in favoriteRestaurants) {
      categoryCounts.update(restaurant.category, (value) => value + 1, ifAbsent: () => 1);
      cityCounts.update(restaurant.city, (value) => value + 1, ifAbsent: () => 1);
    }
    final topCategories = _topKeys(categoryCounts);
    final topCities = _topKeys(cityCounts);
    final avgFavoriteRating = favoriteRestaurants.isEmpty
        ? 0.0
        : favoriteRestaurants
                .map((restaurant) => restaurant.rating)
                .reduce((a, b) => a + b) /
            favoriteRestaurants.length;
    final picks = _restaurants
        .where(
          (restaurant) =>
              topCategories.isEmpty ||
              topCategories.any(
                (category) =>
                    _normalize(restaurant.category).contains(_normalize(category)),
              ),
        )
        .toList()
      ..sort((a, b) => b.rating.compareTo(a.rating));
    final profileStrength =
        ((favoriteRestaurants.length * 18) + (avgFavoriteRating * 5))
            .round()
            .clamp(0, 100);
    return _ChatResponse(
      message:
          'Zovq balin: $profileStrength/100.\nSevdiyin kateqoriyalar: ${topCategories.isEmpty ? 'hele formalasmayib' : topCategories.join(', ')}.\nDaha cox baxdigin seherler: ${topCities.isEmpty ? 'melumat azdir' : topCities.join(', ')}.\nOrta secim keyfiyyetin: ${avgFavoriteRating == 0 ? 'hele formalaşmayib' : avgFavoriteRating.toStringAsFixed(1)}.',
      restaurants: picks.take(3).toList(),
    );
    /*
    return _ChatResponse(
      message:
          'Sənin zövq profilinə görə sevdiyin kateqoriyalar: ${topCategories.isEmpty ? 'hələ formalaşmayıb' : topCategories.join(', ')}.\nDaha çox baxdığın şəhərlər: ${topCities.isEmpty ? 'məlumat azdır' : topCities.join(', ')}.',
      restaurants: picks.take(3).toList(),
    );
    */
  }

  _ChatResponse _buildCampaignResponse(_ChatPreferences prefs) {
    final picks = _restaurants
        .where(
          (restaurant) =>
              restaurant.campaigns.isNotEmpty || restaurant.isSponsored,
        )
        .where((restaurant) {
          if (prefs.city == null) return true;
          return _normalize(restaurant.city) == _normalize(prefs.city!);
        })
        .toList()
      ..sort((a, b) => b.campaigns.length.compareTo(a.campaigns.length));
    final lines = picks
        .take(3)
        .map(
          (restaurant) =>
              '${restaurant.name}: ${restaurant.campaigns.isEmpty ? 'sponsored' : restaurant.campaigns.first.title}',
        )
        .join('\n');
    return _ChatResponse(
      message: picks.isEmpty
          ? 'Aktiv kampaniya görünmür.'
          : 'Aktiv endirim və kampaniyalar:\n$lines',
      restaurants: picks.take(3).toList(),
    );
  }

  _ChatResponse _buildFaqResponse(Restaurant restaurant, String prompt) {
    if (prompt.contains('halal')) {
      return _ChatResponse(
        message:
            '${restaurant.name} ucun halal qeyd yoxdur. Deqiq melumat ucun restoranla birbasa yoxlamaq daha duzgundur.',
        restaurants: [restaurant],
      );
    }
    if (prompt.contains('park')) {
      return _ChatResponse(
        message:
            '${restaurant.name} ucun parking barede ayrica qeyd yoxdur. Deqiq melumat ucun ${restaurant.phone} ile yoxlaya bilersen.',
        restaurants: [restaurant],
      );
    }
    if (prompt.contains('telefon') ||
        prompt.contains('nomre') ||
        prompt.contains('elaqe')) {
      return _ChatResponse(
        message: '${restaurant.name} ucun elaqe nomresi: ${restaurant.phone}.',
        restaurants: [restaurant],
      );
    }
    if (prompt.contains('unvan') || prompt.contains('adres')) {
      return _ChatResponse(
        message: '${restaurant.name} unvani: ${restaurant.address}.',
        restaurants: [restaurant],
      );
    }
    if (prompt.contains('qiymet') || prompt.contains('bahadir')) {
      return _ChatResponse(
        message:
            '${restaurant.name} ucun qiymet araligi ${restaurant.priceRange}-dir.',
        restaurants: [restaurant],
      );
    }
    if (prompt.contains('saat') || prompt.contains('aciq')) {
      return _ChatResponse(
        message:
            '${restaurant.name} ${restaurant.openingTime} - ${restaurant.closingTime} arasi isleyir. Hazirda ${restaurant.isOpen ? 'aciqdir' : 'baglidir'}.',
        restaurants: [restaurant],
      );
    }
    if (prompt.contains('kampaniya') || prompt.contains('endirim')) {
      final campaignText = restaurant.campaigns.isEmpty
          ? 'hazirda aktiv kampaniya gorunmur'
          : restaurant.campaigns.map((item) => item.title).join(', ');
      return _ChatResponse(
        message: '${restaurant.name} ucun $campaignText.',
        restaurants: [restaurant],
      );
    }
    return _ChatResponse(
      message:
          '${restaurant.name}: ${restaurant.description}\nMuhit: ${restaurant.environment}\nQiymet: ${restaurant.priceRange}',
      restaurants: [restaurant],
    );
  }

  /*
  _ChatResponse _buildFaqResponseLegacy(Restaurant restaurant, String prompt) {
    if (prompt.contains('halal')) {
      return _ChatResponse(
        message:
            '${restaurant.name} üçün halal barədə ayrıca sahə yoxdur. Ən yaxın ipucu kateqoriya və menyu məlumatıdır.',
        restaurants: [restaurant],
      );
    }
    if (prompt.contains('park')) {
      return _ChatResponse(
        message:
            '${restaurant.name} üçün parking barədə ayrıca qeyd yoxdur. Dəqiq məlumat üçün ${restaurant.phone} ilə yoxlamaq yaxşıdır.',
        restaurants: [restaurant],
      );
    }
    if (prompt.contains('qiymet') || prompt.contains('bahadir')) {
      return _ChatResponse(
        message:
            '${restaurant.name} üçün qiymət aralığı ${restaurant.priceRange}-dir.',
        restaurants: [restaurant],
      );
    }
    if (prompt.contains('saat') || prompt.contains('aciq')) {
      return _ChatResponse(
        message:
            '${restaurant.name} ${restaurant.openingTime} - ${restaurant.closingTime} arası işləyir. Hazırda ${restaurant.isOpen ? 'açıqdır' : 'bağlıdır'}.',
        restaurants: [restaurant],
      );
    }
    return _ChatResponse(
      message:
          '${restaurant.name}: ${restaurant.description}\nMühit: ${restaurant.environment}\nQiymət: ${restaurant.priceRange}',
      restaurants: [restaurant],
    );
  }

  */

  _ChatResponse _buildFaqDiscoveryResponse(
    String prompt,
    _ChatPreferences prefs,
  ) {
    final candidates = _buildRecommendationResponse(prompt, prefs, null).restaurants;
    if (candidates.isEmpty) {
      return const _ChatResponse(
        message:
            'Bu suali cavablandirmaq ucun restoran adini da yaz. Meselen: "Sea Breeze Lounge parking yeri var?"',
        restaurants: [],
      );
    }
    final names = candidates.take(3).map((restaurant) => restaurant.name).join(', ');
    return _ChatResponse(
      message:
          'Hansi restoran ucun sorusursan? Restoran adini biraz daha tam yaz. Yaxin variantlar: $names.',
      restaurants: candidates.take(3).toList(),
    );
  }

  _ChatResponse _buildReviewSummaryResponse(Restaurant restaurant) {
    if (restaurant.reviews.isEmpty) {
      return _ChatResponse(
        message:
            '${restaurant.name} üçün hələ rəy azdır. Cari reytinq ${restaurant.rating.toStringAsFixed(1)}.',
        restaurants: [restaurant],
      );
    }
    return _ChatResponse(
      message:
          '${restaurant.name} üçün qısa xülasə: orta reytinq ${restaurant.averageRating.toStringAsFixed(1)}, ümumi rəy sayı ${restaurant.reviewCount}. İstifadəçilər əsasən yemək dadını və atmosferi bəyənirlər.',
      restaurants: [restaurant],
    );
  }

  _ChatResponse _buildMenuResponse(Restaurant restaurant, String prompt) {
    if (restaurant.menu.isEmpty) {
      return _ChatResponse(
        message: '${restaurant.name} üçün menyu məlumatı yoxdur.',
        restaurants: [restaurant],
      );
    }
    var items = restaurant.menu;
    if (prompt.contains('kalori') || prompt.contains('saglam')) {
      items = items.where((item) => !_normalize(item.name).contains('fried')).toList();
    }
    final picks = items.take(3).toList();
    return _ChatResponse(
      message: '${restaurant.name} üçün menyu tövsiyələri:\n${picks.map((item) => '${item.name} - ${item.price.toStringAsFixed(1)} AZN').join('\n')}',
      restaurants: [restaurant],
    );
  }

  _ChatResponse _buildPlanResponse(_ChatPreferences prefs) {
    final cityRestaurants = _restaurants.where((restaurant) {
      if (prefs.city == null) return true;
      return _normalize(restaurant.city) == _normalize(prefs.city!);
    }).toList()
      ..sort((a, b) => b.rating.compareTo(a.rating));
    if (cityRestaurants.isEmpty) {
      return const _ChatResponse(
        message: 'Günlük plan üçün uyğun məlumat tapmadım.',
        restaurants: [],
      );
    }
    final picks = cityRestaurants.take(3).toList();
    return _ChatResponse(
      message:
          '${prefs.city ?? 'Şəhər'} üçün qısa yemək planı:\nSəhər: ${picks[0].name}\nNahar: ${picks.length > 1 ? picks[1].name : picks[0].name}\nAxşam: ${picks.length > 2 ? picks[2].name : picks[0].name}',
      restaurants: picks,
    );
  }

  _ChatResponse _buildReservationResponse(
    String prompt,
    _ChatPreferences prefs,
    Restaurant? matchedRestaurant,
  ) {
    final recommendations = _buildRecommendationResponse(prompt, prefs, null).restaurants;
    final candidate =
        matchedRestaurant ?? (recommendations.isNotEmpty ? recommendations.first : null);
    final guestCount = _extractGuestCount(prompt) ?? 2;
    final time = _extractTime(prompt) ?? 'uyğun saat';
    if (candidate == null) {
      return const _ChatResponse(
        message: 'Rezervasiya üçün uyğun restoran seçə bilmədim.',
        restaurants: [],
      );
    }
    final available = candidate.availability.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .take(3)
        .join(', ');
    return _ChatResponse(
      message:
          'Rezervasiya köməkçisi:\n${candidate.name} üçün $guestCount nəfərlik, $time rezervasiya niyyəti başa düşüldü.\nGörünən boş saatlar: ${available.isEmpty ? 'məlumat yoxdur' : available}.',
      restaurants: [candidate],
    );
  }

  Restaurant? _findRestaurantByPrompt(String prompt) {
    final normalizedPrompt = _normalize(prompt);
    final promptTokens = _tokenize(prompt);
    Restaurant? best;
    var bestScore = 0.0;
    for (final restaurant in _restaurants) {
      final score = _restaurantMatchScore(
        normalizedPrompt,
        promptTokens,
        restaurant,
      );
      if (score > bestScore) {
        bestScore = score;
        best = restaurant;
      }
    }
    return bestScore >= 2.5 ? best : null;
  }

  double _restaurantMatchScore(
    String normalizedPrompt,
    Set<String> promptTokens,
    Restaurant restaurant,
  ) {
    final haystack = _restaurantHaystack(restaurant);
    final normalizedName = _normalize(restaurant.name);
    final nameTokens = _tokenize(restaurant.name);
    final aliases = _restaurantAliases(restaurant);

    var score = _keywordScore(promptTokens, haystack).toDouble();
    if (normalizedPrompt.contains(normalizedName) ||
        normalizedName.contains(normalizedPrompt)) {
      score += 6;
    }
    if (aliases.any(
      (alias) => normalizedPrompt.contains(alias) || alias.contains(normalizedPrompt),
    )) {
      score += 5;
    }

    for (final token in promptTokens) {
      if (token.length < 3) continue;
      if (normalizedName.contains(token)) {
        score += 1.6;
      }
      if (nameTokens.any((nameToken) => nameToken.startsWith(token))) {
        score += 1.2;
      }
      if (token.length >= 4 &&
          nameTokens.any(
            (nameToken) =>
                nameToken.contains(token) || token.contains(nameToken),
          )) {
        score += 1.1;
      }
      if (token.length >= 4 &&
          nameTokens.any((nameToken) => _isCloseTokenMatch(token, nameToken))) {
        score += 1.0;
      }
      if (aliases.any((alias) => alias.contains(token))) {
        score += 1.2;
      }
    }

    return score;
  }

  bool _isCloseTokenMatch(String a, String b) {
    if ((a.length - b.length).abs() > 2) return false;
    if (a == b) return true;
    var mismatches = 0;
    final limit = a.length < b.length ? a.length : b.length;
    for (var i = 0; i < limit; i++) {
      if (a[i] != b[i]) {
        mismatches++;
        if (mismatches > 1) return false;
      }
    }
    mismatches += (a.length - b.length).abs();
    return mismatches <= 1;
  }

  List<String> _buildReasonLabels(Restaurant restaurant, _ChatPreferences prefs) {
    final reasons = <String>[
      '${restaurant.rating.toStringAsFixed(1)} reytinq',
      restaurant.priceRange,
    ];
    if (prefs.city != null) reasons.add(restaurant.city);
    if (prefs.district != null) reasons.add(restaurant.district);
    if (prefs.requireFamily && _normalize(restaurant.environment).contains('ail')) {
      reasons.add('aile ucun uyğundur');
    }
    if (prefs.requireRomantic) {
      reasons.add('romantik aksam ucun uyğundur');
    }
    if (prefs.requireLuxury) {
      reasons.add('premium secimdir');
    }
    if (prefs.requireComfort) {
      reasons.add('sakit ve rahat atmosfer');
    }
    if (prefs.requireLiveMusic && restaurant.hasLiveMusic) {
      reasons.add('canli musiqi');
    }
    if (prefs.requireOutdoor && restaurant.isOutdoor) {
      reasons.add('aciq hava');
    }
    if (prefs.requireOpenNow && restaurant.isOpen) {
      reasons.add('indi aciqdir');
    }
    if (prefs.maxPrice != null && _pricePoint(restaurant.priceRange) <= prefs.maxPrice!) {
      reasons.add('budceye uyğundur');
    }
    if (reasons.length < 4) reasons.add(restaurant.category);
    return reasons;
  }

  double? _distanceKm(Restaurant restaurant) {
    if (_currentPosition == null ||
        restaurant.latitude == null ||
        restaurant.longitude == null) {
      return null;
    }
    final meters = Geolocator.distanceBetween(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      restaurant.latitude!,
      restaurant.longitude!,
    );
    return meters / 1000;
  }

  String _restaurantHaystack(Restaurant restaurant) {
    return _normalize([
      restaurant.name,
      restaurant.city,
      restaurant.district,
      restaurant.category,
      restaurant.environment,
      restaurant.description,
      restaurant.priceRange,
      ..._restaurantAliases(restaurant),
    ].join(' '));
  }

  List<String> _restaurantAliases(Restaurant restaurant) {
    final normalizedName = _normalize(restaurant.name);
    final tokens = _tokenize(restaurant.name).toList();
    final aliases = <String>{
      normalizedName,
      if (tokens.length >= 2) '${tokens.first} ${tokens[1]}',
      if (tokens.isNotEmpty) tokens.first,
      if (tokens.length >= 3) '${tokens.first} ${tokens[1]} ${tokens[2]}',
    };
    if (normalizedName.contains('lounge')) {
      aliases.add(normalizedName.replaceAll(' lounge', ''));
    }
    if (normalizedName.contains('restorani')) {
      aliases.add(normalizedName.replaceAll(' restorani', ''));
    }
    if (normalizedName.contains('restoran')) {
      aliases.add(normalizedName.replaceAll(' restoran', ''));
    }
    return aliases.toList();
  }

  int _keywordScore(Iterable<String> tokens, String haystack) =>
      tokens.where((token) => haystack.contains(token)).length;

  Set<String> _tokenize(String text) => _normalize(text)
      .split(RegExp(r'[^a-z0-9]+'))
      .where((token) => token.length >= 2)
      .where((token) => !_stopWords.contains(token))
      .toSet();

  /*
  String _normalize(String text) => text
      .toLowerCase()
      .replaceAll('ə', 'e')
      .replaceAll('ı', 'i')
      .replaceAll('ğ', 'g')
      .replaceAll('ç', 'c')
      .replaceAll('ş', 's')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u')
      .replaceAll('ə', 'e')
      .replaceAll('ı', 'i')
      .replaceAll('ğ', 'g')
      .replaceAll('ç', 'c')
      .replaceAll('ş', 's')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u')
      .replaceAll('ə', 'e')
      .replaceAll('ı', 'i')
      .replaceAll('ğ', 'g')
      .replaceAll('ç', 'c')
      .replaceAll('ş', 's')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u')
      .replaceAll('ə', 'e')
      .replaceAll('ı', 'i')
      .replaceAll('ğ', 'g')
      .replaceAll('ç', 'c')
      .replaceAll('ş', 's')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u')
      .replaceAll('ə', 'e')
      .replaceAll('ı', 'i')
      .replaceAll('ğ', 'g')
      .replaceAll('ç', 'c')
      .replaceAll('ş', 's')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u');

  */

  String _normalize(String text) => text
      .toLowerCase()
      .replaceAll('ə', 'e')
      .replaceAll('ı', 'i')
      .replaceAll('ğ', 'g')
      .replaceAll('ç', 'c')
      .replaceAll('ş', 's')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u')
      .replaceAll('É™', 'e')
      .replaceAll('Ä±', 'i')
      .replaceAll('ÄŸ', 'g')
      .replaceAll('Ã§', 'c')
      .replaceAll('ÅŸ', 's')
      .replaceAll('Ã¶', 'o')
      .replaceAll('Ã¼', 'u')
      .replaceAll('â€¢', ' ')
      .replaceAll('’', "'")
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  List<String> _topKeys(Map<String, int> values) {
    final items = values.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return items.take(3).map((entry) => entry.key).toList();
  }

  bool _isGreetingPrompt(String prompt) =>
      _hasAny(prompt, const ['salam', 'salamlar', 'salam aleykum', 'hello', 'hi']);

  bool _isNearbyPrompt(String prompt) =>
      _hasAny(prompt, const ['yaxin', 'nearby', 'mene yaxin', 'yanimda']);

  bool _isCampaignPrompt(String prompt) =>
      _hasAny(prompt, const ['kampaniya', 'endirim', 'discount', 'promo']);

  bool _isFaqPrompt(String prompt) =>
      _hasAny(prompt, const ['halal', 'park', 'qiymet', 'bahadir', 'saat', 'aciq']);

  bool _isReviewPrompt(String prompt) =>
      _hasAny(prompt, const ['rey', 'review', 'xulase', 'summary']);

  bool _isMenuPrompt(String prompt) =>
      _hasAny(prompt, const ['menyu', 'kalori', 'saglam', 'diet']);

  bool _isPlanPrompt(String prompt) =>
      _hasAny(prompt, const ['planla', 'tur', '1 gun', 'bir gun']);

  bool _isTastePrompt(String prompt) =>
      _hasAny(prompt, const ['zovq', 'sevirem', 'mene uygun']);

  bool _isReservationPrompt(String prompt) =>
      _hasAny(prompt, const ['bron', 'rezerv', 'book', 'reservation']);

  bool _isBestPrompt(String prompt) =>
      _hasAny(prompt, const ['en yaxsi', 'en yaxshi', 'best', 'top', 'meshur']);

  int? _extractGuestCount(String prompt) {
    final match = RegExp(r'(\d+)\s*nefer').firstMatch(_normalize(prompt));
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  String? _extractTime(String prompt) {
    final normalized = _normalize(prompt);
    final hourMinute = RegExp(r'saat\s*(\d{1,2})(?::(\d{2}))?').firstMatch(normalized);
    if (hourMinute != null) {
      final hour = hourMinute.group(1)!;
      final minute = hourMinute.group(2) ?? '00';
      return '$hour:$minute';
    }
    final bareTime = RegExp(r'\b(\d{1,2}):(\d{2})\b').firstMatch(normalized);
    if (bareTime != null) {
      return '${bareTime.group(1)}:${bareTime.group(2)}';
    }
    return null;
  }

  bool _hasAny(String text, List<String> values) => values.any(text.contains);

  double _pricePoint(String text) {
    final matches = RegExp(r'(\d+)').allMatches(text);
    if (matches.isEmpty) return 0;
    final numbers = matches.map((m) => double.parse(m.group(1)!)).toList();
    return numbers.reduce((a, b) => a + b) / numbers.length;
  }

  String? _extractCategory(String lower) {
    if (_hasAny(lower, const ['kabab', 'grill'])) return 'grill';
    if (_hasAny(lower, const ['fine', 'romantik'])) return 'fine';
    if (_hasAny(lower, const ['coffee', 'cafe', 'qehve'])) return 'cafe';
    if (_hasAny(lower, const ['pizza', 'italian'])) return 'pizza';
    if (_hasAny(lower, const ['baliq', 'seafood'])) return 'seafood';
    if (_hasAny(lower, const ['burger', 'fast food', 'fastfood'])) return 'burger';
    if (_hasAny(lower, const ['desert', 'sirniyyat', 'sweet'])) return 'dessert';
    if (_hasAny(lower, const ['steak'])) return 'steak';
    if (_hasAny(lower, const ['milli', 'azerbaycan', 'azerbaijan'])) {
      return 'azerbaijani';
    }
    return null;
  }

  _ChatPreferences _extractPreferences(String prompt) {
    final lower = _normalize(prompt);
    return _ChatPreferences(
      requireLiveMusic: _hasAny(lower, const ['canli', 'musiqi']),
      requireOutdoor: _hasAny(lower, const ['aciq hava', 'deniz', 'terrace']),
      requireOpenNow: _hasAny(lower, const ['indi aciq', 'hazirda aciq']),
      requireFamily: _hasAny(lower, const ['aile', 'usaq', 'family']),
      requireRomantic: _hasAny(
        lower,
        const ['romantik', 'ad gunu', 'sam yemeyi', 'sakit yer', 'date'],
      ),
      requireLuxury: _hasAny(
        lower,
        const ['premium', 'luxury', 'bahali', 'ozel yer', 'vip'],
      ),
      requireComfort: _hasAny(
        lower,
        const ['kefim yoxdur', 'rahat', 'comfort', 'sakit atmosfer', 'dinclik'],
      ),
      maxPrice: _extractBudgetCap(lower),
      minRating: _isBestPrompt(lower) ? 4.0 : null,
      categoryKeyword: _extractCategory(lower),
      environmentKeyword: null,
      city: _extractCity(lower),
      district: _extractDistrict(lower),
    );
  }

  String? _extractCity(String lower) {
    for (final entry in _cityMatchers.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return null;
  }

  String? _extractDistrict(String lower) {
    for (final entry in _districtMatchers.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return null;
  }

  static Map<String, String> _buildCityMatchers() {
    final matchers = <String, String>{};
    for (final city in cities) {
      final name = _normalizeStatic(city.name);
      for (final variant in {
        name,
        '${name}da',
        '${name}de',
        '${name}daki',
        '${name}deki',
        '${name}nin',
      }) {
        matchers[variant] = city.name;
      }
    }
    matchers.addAll(const {
      'baku': 'Baki',
      'sheki': 'Şəki',
      'gencde': 'Gəncə',
      'nakhchivan': 'Naxçıvan',
    });
    return matchers;
  }

  static Map<String, String> _buildDistrictMatchers() {
    final matchers = <String, String>{};
    for (final city in cities) {
      for (final district in city.districts) {
        final name = _normalizeStatic(district);
        for (final variant in {
          name,
          '${name}da',
          '${name}de',
          '${name}daki',
          '${name}deki',
          '${name}nin',
        }) {
          matchers[variant] = district;
        }
      }
    }
    matchers.addAll(const {
      'sabail': 'Səbail',
      'nerimanov': 'Nərimanov',
      'nesimi': 'Nəsimi',
      'xetai': 'Xətai',
      'iceri seher': 'İçəri Şəhər',
      'kepez': 'Kəpəz',
    });
    return matchers;
  }

  /*
  static String _normalizeStatic(String text) => text
      .toLowerCase()
      .replaceAll('ə', 'e')
      .replaceAll('ı', 'i')
      .replaceAll('ğ', 'g')
      .replaceAll('ç', 'c')
      .replaceAll('ş', 's')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u')
      .replaceAll('ə', 'e')
      .replaceAll('ı', 'i')
      .replaceAll('ğ', 'g')
      .replaceAll('ç', 'c')
      .replaceAll('ş', 's')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u');

  */

  static String _normalizeStatic(String text) => text
      .toLowerCase()
      .replaceAll('ə', 'e')
      .replaceAll('ı', 'i')
      .replaceAll('ğ', 'g')
      .replaceAll('ç', 'c')
      .replaceAll('ş', 's')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u')
      .replaceAll('É™', 'e')
      .replaceAll('Ä±', 'i')
      .replaceAll('ÄŸ', 'g')
      .replaceAll('Ã§', 'c')
      .replaceAll('ÅŸ', 's')
      .replaceAll('Ã¶', 'o')
      .replaceAll('Ã¼', 'u');

  double? _extractBudgetCap(String lower) {
    if (_hasAny(lower, const ['ucuz', 'serfeli', 'butce', 'baha olmasin'])) {
      return 25;
    }
    if (_hasAny(lower, const ['orta butce', 'normal qiymet'])) {
      return 45;
    }
    final perPerson = RegExp(r'(\d+)\s*manat').firstMatch(lower);
    if (perPerson != null) {
      return double.tryParse(perPerson.group(1)!);
    }
    return null;
  }

  static const Set<String> _stopWords = {
    've',
    'ile',
    'ucun',
    'ucon',
    'bir',
    'bu',
    'meni',
    'mene',
    'olan',
    'hansi',
    'harda',
    'harada',
    'restoran',
    'yer',
    'mekan',
    'daha',
    'kimi',
    'var',
    'de',
    'da',
  };

  @override
  void dispose() {
    _controller.dispose();
    _speech.stop();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: const Color(0xFF182033),
      appBar: AppBar(
        title: Text(loc.translate('aiChatTitle')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF202A40),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFF3A4766)),
                ),
                child: const Text(
                  'Pulsuz lokal assistant',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isUser = message.role == _ChatRole.user;
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    constraints: const BoxConstraints(maxWidth: 420),
                    decoration: BoxDecoration(
                      color: isUser
                          ? const Color(0xFF355C7D)
                          : const Color(0xFF202A40),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isUser
                            ? const Color(0xFF4F7495)
                            : const Color(0xFF3A4766),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message.text,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: isUser ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                        if (message.restaurants.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          ...message.restaurants.map(
                            (restaurant) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.restaurant,
                                    size: 18,
                                    color: Color(0xFFB8D8FF),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${restaurant.name} • ${restaurant.city} • ${restaurant.priceRange}',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading) const LinearProgressIndicator(minHeight: 2),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _isLoading ? null : _toggleVoice,
                    icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                      cursorColor: Colors.white,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendPrompt(),
                      decoration: const InputDecoration(
                        hintStyle: TextStyle(color: Colors.white70),
                        filled: true,
                        fillColor: Color(0xFF202A40),
                        hintText: 'Harada yemək yeyim?',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD7EAFE),
                      foregroundColor: const Color(0xFF182033),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: _isLoading ? null : _sendPrompt,
                    child: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatResponse {
  const _ChatResponse({required this.message, required this.restaurants});

  final String message;
  final List<Restaurant> restaurants;
}

class _ChatPreferences {
  const _ChatPreferences({
    required this.requireLiveMusic,
    required this.requireOutdoor,
    required this.requireOpenNow,
    required this.requireFamily,
    required this.requireRomantic,
    required this.requireLuxury,
    required this.requireComfort,
    required this.maxPrice,
    required this.minRating,
    required this.categoryKeyword,
    required this.environmentKeyword,
    required this.city,
    required this.district,
  });

  final bool requireLiveMusic;
  final bool requireOutdoor;
  final bool requireOpenNow;
  final bool requireFamily;
  final bool requireRomantic;
  final bool requireLuxury;
  final bool requireComfort;
  final double? maxPrice;
  final double? minRating;
  final String? categoryKeyword;
  final String? environmentKeyword;
  final String? city;
  final String? district;
}

enum _ChatRole { user, assistant }

class _ChatMessage {
  const _ChatMessage({
    required this.role,
    required this.text,
    this.restaurants = const [],
  });

  final _ChatRole role;
  final String text;
  final List<Restaurant> restaurants;
}
