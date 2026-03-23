import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [
    Locale('az'),
    Locale('en'),
    Locale('ru'),
    Locale('tr'),
  ];

  static const Map<String, String> _azValues = {
    'appTitle': 'Azərbaycan Restoran Bələdçisi',
    'citiesAndDistrictsTitle': 'Şəhərlər və rayonlar',
    'drawerMenuLabel': 'Menyu',
    'drawerCities': 'Şəhərlər',
    'drawerProfile': 'Profil',
    'drawerAdmin': 'Admin paneli',
    'drawerFavorites': 'Sevimlilər',
    'popularSectionTitle': 'Populyar',
    'topRatedSectionTitle': 'Ən yüksək reytinqli restoranlar',
    'newRestaurantsSectionTitle': 'Yeni restoranlar',
    'topTenTitle': 'Top 10 restoran',
    'aiRecommendationTitle': 'AI tövsiyələri',
    'aiRecommendationSubtitle': 'İstifadənizə görə seçilmiş təkliflər',
    'citiesSearchHint': 'Şəhər və ya rayon adı ilə axtarın',
    'cityIntroTitle': 'Bütün Azərbaycan şəhərləri',
    'cityIntroBody':
        'Şəhər seçin, restoranları araşdırın və ya yeni siyahı əlavə edin.',
    'cityRestaurantCount': '{count} restoran',
    'cityNoRestaurants':
        'Bu şəhərdə hələ restoran yoxdur. Restoran sahibi olaraq məlumat əlavə edə bilərsiniz.',
    'ownerActionLabel': 'Restoran sahibi? Məlumat əlavə edin',
    'citySearchEmpty': 'Axtarışa uyğun şəhər tapılmadı.',
    'restaurantsInCity': '{city} restoranları',
    'districtCount': '{count} rayon',
    'viewRestaurants': 'Restoranlara bax',
    'searchHeading': 'Restoran axtar',
    'searchHint': 'Adla və ya kateqoriya ilə axtar',
    'filterFamily': 'Ailə üçün uyğundur',
    'filterKids': 'Uşaqlarla uyğun',
    'filterClub': 'Klub',
    'filterFastFood': 'Fast food',
    'filterExpensive': 'Bahalı',
    'filterCheap': 'Ucuz',
    'filterOutdoor': 'Açıq hava',
    'filterMusic': 'Canlı musiqi',
    'filterOpen': 'İndi açıqdır',
    'filterToday': 'Bu gün mövcuddur',
    'filterFavorites': 'Sevimlilər',
    'nearbyEnable': 'Yaxın məkanlar',
    'nearbyDisable': 'Yaxın filtrini söndür',
    'nearbyStatus': '5 km radiusda olan restoranlar göstərilir.',
    'nearbyListTitle': 'Yaxın məkanlar',
    'nearbyListButton': 'Yaxın restoranları tap',
    'nearbyListEmpty': '5 km-də restoran tapılmadı.',
    'mapButton': 'Xəritədə tap',
    'mapHeading': '{city} xəritəsi',
    'mapMarkersTitle': 'Restoran koordinatları',
    'mapMarkersEmpty': 'Xəritə üçün koordinat tapılmadı.',
    'mapNoCoordinates': 'Koordinat məlumatı yoxdur',
    'nearestHeading': 'Ən yaxın 3 məkan',
    'resultsSummary': '{count} nəticə (ümumi {total})',
    'resultsNone': 'Bu filtrə uyğun restoran tapılmadı.',
    'ratingNone': 'Reytinq yoxdur',
    'availabilityTitle': 'Boş masa saatları',
    'campaignSection': 'Kampaniyalar',
    'happyHourLabel': 'Happy hour',
    'menuSection': 'Menyu',
    'imageGalleryTitle': 'Şəkillər',
    'contactSection': 'Əlaqə',
    'hoursLabel': 'İş saatları',
    'websiteLabel': 'Veb-sayt',
    'instagramLabel': 'Instagram',
    'qrMenuLabel': 'QR menyu',
    'openLinkLabel': 'Linki aç',
    'closeLabel': 'Bağla',
    'callHint': 'Zəng etmək üçün toxun',
    'emailHint': 'E-poçt göndərmək üçün toxun',
    'reviewSection': 'Rəy yaz',
    'reviewsSection': 'Rəylər',
    'reviewLabel': 'Rəyiniz',
    'reviewHint': 'Nəyi bəyəndiniz?',
    'nameLabel': 'Adınız (istəyə bağlı)',
    'ratingLabel': 'Qiymət',
    'submitReview': 'Rəy göndər',
    'reviewRequired': 'Zəhmət olmasa rəy yazın.',
    'reviewThankYou': 'Rəyiniz üçün təşəkkürlər.',
    'reservationFloating': 'Rezervasiya et',
    'reservationTitle': 'Rezervasiya',
    'reservationMissingDateTime': 'Tarix və saat seçin.',
    'selectDate': 'Tarix seçin',
    'selectTime': 'Saat seçin',
    'contactField': 'Əlaqə (telefon/e-mail)',
    'guestLabel': 'Nəfər sayı',
    'maxGuestsNote': 'Maksimum 10 nəfər',
    'confirmReservation': 'Rezervasiyanı təsdiqlə',
    'ownerFormTitle': 'Restoran sahibi məlumatı əlavə edin',
    'cityDistrictLabel': 'Şəhər və rayon',
    'zipCodeLabel': 'Poçt kodu',
    'zipCodeHint': 'AZ1000',
    'zipCodeInvalid': 'Etibarlı poçt kodu daxil edin',
    'districtChipHint': 'Tez rayon seçimi',
    'districtChipsEmpty': 'Uyğun rayon tapılmadı',
    'restaurantNameLabel': 'Restoran adı',
    'cityLabel': 'Şəhər',
    'categoryLabel': 'Kateqoriya',
    'addressLabel': 'Ünvan',
    'latitudeLabel': 'Enlik',
    'longitudeLabel': 'Uzunluq',
    'phoneLabel': 'Telefon (istəyə bağlı)',
    'emailLabel': 'Email (istəyə bağlı)',
    'submitButton': 'Göndər',
    'profileStatsTitle': 'Profil statistikası',
    'favoritesStat': 'Sevimli restoranlar',
    'favoritesPageTitle': 'Sevimli restoranlar',
    'profilePageTitle': 'Profil',
    'reservationsStat': 'Rezervasiyalar',
    'reviewsStat': 'Rəylər',
    'averageRating': 'Orta reytinq',
    'noReviewsYet': 'İstifadəçilər hələ reytinq verməyib.',
    'favoritesEmpty': 'Sevimli restoranlar seçilməyib.',
    'recentReviewsTitle': 'Son rəylər və səs vermələr',
    'recentReservationsTitle': 'Son rezervasiyalar',
    'recentFavoritesTitle': 'Sevimli fəaliyyətlər',
    'languageLabel': 'Dil',
    'languageChanged': 'Dil dəyişdirildi: {language}',
    'themeModeLabel': 'Tema',
    'themeLight': 'Açıq',
    'themeDark': 'Tünd',
    'themeSystem': 'Sistem',
    'languageAz': 'Azərbaycanca',
    'languageEn': 'İngilis dili',
    'languageRu': 'Rus dili',
    'languageTr': 'Türkcə (Azərbaycan)',
    'locationDenied': 'Yer tapılmadı: {error}',
    'errorPrefix': 'Xəta:',
    'menuManager': 'Menyu meneceri',
    'refreshLabel': 'Yenilə',
    'currentMenuTitle': 'Hazırkı menyu',
    'currentImagesTitle': 'Hazırkı şəkillər',
    'newMealTitle': 'Yeni yemək əlavə et',
    'newImageTitle': 'Yeni şəkil əlavə et',
    'imageUrlLabel': 'Şəkil URL',
    'priceRangeTitle': 'Qiymət aralığının yenilənməsi',
    'availabilityManagementTitle': 'Boş masa saatları',
    'submissionsTitle': 'Son göndərişlər',
    'favoriteActionAdded': '{name} favoritlərə əlavə edildi',
    'favoriteActionRemoved': '{name} favoritlərdən çıxarıldı',
    'reservationSuccess':
        'Rezervasiya təsdiqləndi: {date} saat {time} üçün {guests} nəfər.',
    'loginTitle': 'Giriş',
    'loginSubtitle':
        'Sevimliləri və eksklüziv yenilikləri görmək üçün daxil olun.',
    'brandName': 'Garcon',
    'brandTagline': 'Evdəki kimi hiss etdiyiniz premium restoran təcrübəsi',
    'onboardingTitle': 'Premium restoran təcrübəsini bir yerdə kəşf edin',
    'onboardingBody':
        'Xəritədə restoran tapın, masa rezerv edin, favoritləri saxlayın və şəhəri bir axında kəşf edin.',
    'onboardingBadge': 'Premium Restoran Bələdçisi',
    'onboardingFeatureMapTitle': 'Xəritə və marşrut',
    'onboardingFeatureMapBody':
        'Restoranları xəritədə görün və naviqasiyanı dərhal başladın.',
    'onboardingFeatureReserveTitle': 'Ağıllı rezervasiya',
    'onboardingFeatureReserveBody':
        'Masa, saat və nəfər sayını bir axında seçib təsdiqləyin.',
    'onboardingFeatureRewardsTitle': 'Bonus və favoritlər',
    'onboardingFeatureRewardsBody':
        'Məkanları yadda saxlayın, bonus yığın və istənilən cihazdan geri qayıdın.',
    'onboardingEnterButton': 'Garcon-a daxil ol',
    'emailFieldLabel': 'Email',
    'passwordFieldLabel': 'Şifrə',
    'emailSignInButton': 'Email ilə davam et',
    'createAccountButton': 'Hesab yarat',
    'googleSignInButton': 'Google ilə davam et',
    'appleSignInButton': 'Apple ilə davam et',
    'loginOrContinue': 'Yoxsa bu variantlardan istifadə edin',
    'authFieldRequired': 'Email və şifrə daxil edin.',
    'passwordTooShort': 'Şifrə ən azı 6 simvol olmalıdır.',
    'authToggleToSignUp': 'Yeni istifadəçisiniz? Hesab yaradın.',
    'authToggleToSignIn': 'Artıq hesabınız var? Daxil olun.',
    'appleUnavailable': 'Apple girişi bu platformada mümkün deyil.',
    'signOutLabel': 'Çıxış',
    'notificationNewRestaurantTitle': 'Yeni restoran açıldı',
    'notificationNewRestaurantBody': 'Yeni restoran kataloqa əlavə olundu',
    'voiceSearchListening': 'Dinlənilir...',
    'voiceSearchStopped': 'Səsli axtarış dayandırıldı.',
    'voiceSearchUnavailable': 'Bu cihazda səsli axtarış hazır deyil.',
    'voiceSearchNoMatch': 'Səs tanınmadı. Yenidən cəhd edin.',
    'voiceSearchError': 'Səsli axtarış xətası: {error}',
    'accessibilityLabel': 'Əlçatanlıq',
    'textSizeLabel': 'Mətn ölçüsü',
    'highContrastLabel': 'Yüksək kontrast',
  };

  static const Map<String, String> _enValues = {
    'appTitle': 'Azerbaijan Restaurant Guide',
    'citiesAndDistrictsTitle': 'Cities & Districts',
    'drawerMenuLabel': 'Menu',
    'drawerCities': 'Cities',
    'drawerProfile': 'Profile',
    'drawerAdmin': 'Admin Panel',
    'drawerFavorites': 'My favorites',
    'popularSectionTitle': 'Popular',
    'topRatedSectionTitle': 'Top rated',
    'newRestaurantsSectionTitle': 'New restaurants',
    'topTenTitle': 'Top 10 restaurants',
    'aiRecommendationTitle': 'AI recommendations',
    'aiRecommendationSubtitle': 'Tailored picks powered by your usage',
    'citiesSearchHint': 'Search by city or district',
    'cityIntroTitle': 'All Azerbaijani cities',
    'cityIntroBody':
        'Pick a city, explore restaurants, or submit a new listing.',
    'cityRestaurantCount': '{count} restaurants',
    'cityNoRestaurants': 'No restaurants yet. Owners can submit their menus.',
    'ownerActionLabel': 'Restaurant owner? Submit your menu',
    'citySearchEmpty': 'No cities matched your search.',
    'restaurantsInCity': '{city} restaurants',
    'districtCount': '{count} district(s)',
    'viewRestaurants': 'View restaurants',
    'searchHeading': 'Find a restaurant',
    'searchHint': 'Search by name or category',
    'filterFamily': 'Family friendly',
    'filterKids': 'Kid friendly',
    'filterClub': 'Club',
    'filterFastFood': 'Fast food',
    'filterExpensive': 'Expensive',
    'filterCheap': 'Budget',
    'filterOutdoor': 'Outdoor seating',
    'filterMusic': 'Live music',
    'filterOpen': 'Open now',
    'filterToday': 'Available today',
    'filterFavorites': 'Favorites',
    'nearbyEnable': 'Nearby spots',
    'nearbyDisable': 'Disable nearby filter',
    'nearbyStatus': 'Showing restaurants within 5 km.',
    'nearbyListTitle': 'Near me',
    'nearbyListButton': 'Find nearby restaurants',
    'nearbyListEmpty': 'No restaurants found within 5 km.',
    'mapButton': 'Find on map',
    'mapHeading': '{city} on the map',
    'mapMarkersTitle': 'Restaurant coordinates',
    'mapMarkersEmpty': 'No coordinates available for the map.',
    'mapNoCoordinates': 'Coordinates not available',
    'nearestHeading': 'Closest 3 spots',
    'resultsSummary': '{count} results (out of {total})',
    'resultsNone': 'No restaurants found for this filter.',
    'ratingNone': 'No rating yet',
    'availabilityTitle': 'Available slots',
    'campaignSection': 'Campaigns',
    'happyHourLabel': 'Happy hour',
    'menuSection': 'Menu',
    'imageGalleryTitle': 'Image gallery',
    'contactSection': 'Contact',
    'hoursLabel': 'Hours',
    'websiteLabel': 'Website',
    'instagramLabel': 'Instagram',
    'qrMenuLabel': 'QR menu',
    'openLinkLabel': 'Open link',
    'closeLabel': 'Close',
    'callHint': 'Tap to call',
    'emailHint': 'Tap to email',
    'reviewSection': 'Leave a review',
    'reviewsSection': 'Reviews',
    'reviewLabel': 'Your review',
    'reviewHint': 'What did you enjoy?',
    'nameLabel': 'Your name (optional)',
    'ratingLabel': 'Rating',
    'submitReview': 'Submit review',
    'reviewRequired': 'Please enter a review.',
    'reviewThankYou': 'Thank you for the review.',
    'reservationFloating': 'Book a table',
    'reservationTitle': 'Reservation',
    'reservationMissingDateTime': 'Please select a date and time.',
    'selectDate': 'Select date',
    'selectTime': 'Select time',
    'contactField': 'Contact (phone/email)',
    'guestLabel': 'Guests',
    'maxGuestsNote': 'Up to 10 guests',
    'confirmReservation': 'Confirm reservation',
    'ownerFormTitle': 'Owner info',
    'cityDistrictLabel': 'City & district',
    'zipCodeLabel': 'Zip code',
    'zipCodeHint': 'AZ1000',
    'zipCodeInvalid': 'Enter a valid zip code',
    'districtChipHint': 'Quick district picks',
    'districtChipsEmpty': 'No matching districts',
    'restaurantNameLabel': 'Restaurant name',
    'cityLabel': 'City',
    'categoryLabel': 'Category',
    'addressLabel': 'Address',
    'latitudeLabel': 'Latitude',
    'longitudeLabel': 'Longitude',
    'phoneLabel': 'Phone (optional)',
    'emailLabel': 'Email (optional)',
    'submitButton': 'Send',
    'profileStatsTitle': 'Profile insights',
    'favoritesStat': 'Favorite restaurants',
    'favoritesPageTitle': 'My favorites',
    'profilePageTitle': 'Profile',
    'reservationsStat': 'Reservations',
    'reviewsStat': 'Reviews',
    'averageRating': 'Average rating',
    'noReviewsYet': 'No reviews yet.',
    'favoritesEmpty': 'You have not saved any favorites yet.',
    'recentReviewsTitle': 'Latest review votes',
    'recentReservationsTitle': 'Recent reservations',
    'recentFavoritesTitle': 'Favorite activity',
    'languageLabel': 'Language',
    'languageChanged': 'Language changed: {language}',
    'themeModeLabel': 'Theme',
    'themeLight': 'Light',
    'themeDark': 'Dark',
    'themeSystem': 'System',
    'languageAz': 'Azerbaijani',
    'languageEn': 'English',
    'languageRu': 'Russian',
    'languageTr': 'Turkish (Azerbaijan)',
    'locationDenied': 'Location unavailable: {error}',
    'errorPrefix': 'Error:',
    'menuManager': 'Menu manager',
    'refreshLabel': 'Refresh',
    'currentMenuTitle': 'Current menu',
    'currentImagesTitle': 'Current images',
    'newMealTitle': 'Add a meal',
    'newImageTitle': 'Add an image',
    'imageUrlLabel': 'Image URL',
    'priceRangeTitle': 'Update price range',
    'availabilityManagementTitle': 'Available slots',
    'submissionsTitle': 'Recent submissions',
    'favoriteActionAdded': '{name} added to favorites',
    'favoriteActionRemoved': '{name} removed from favorites',
    'reservationSuccess':
        'Reservation confirmed: {date} at {time} for {guests} guests.',
    'loginTitle': 'Sign in',
    'loginSubtitle': 'Unlock favorites and premium restaurant updates.',
    'brandName': 'Garcon',
    'brandTagline': 'A fine dining experience where you feel at home',
    'onboardingTitle': 'Discover the premium restaurant experience in one place',
    'onboardingBody':
        'Find restaurants on the map, reserve tables, save favorites, and explore the city in one branded flow.',
    'onboardingBadge': 'Premium Restaurant Guide',
    'onboardingFeatureMapTitle': 'Map and directions',
    'onboardingFeatureMapBody':
        'See restaurants on the map and start navigation instantly.',
    'onboardingFeatureReserveTitle': 'Smart reservations',
    'onboardingFeatureReserveBody':
        'Choose tables, time, and guests in one smooth flow.',
    'onboardingFeatureRewardsTitle': 'Rewards and favorites',
    'onboardingFeatureRewardsBody':
        'Save places, collect bonuses, and return from any device.',
    'onboardingEnterButton': 'Enter Garcon',
    'emailFieldLabel': 'Email address',
    'passwordFieldLabel': 'Password',
    'emailSignInButton': 'Continue with email',
    'createAccountButton': 'Create account',
    'googleSignInButton': 'Continue with Google',
    'appleSignInButton': 'Continue with Apple',
    'loginOrContinue': 'Or continue with',
    'authFieldRequired': 'Email and password are required.',
    'passwordTooShort': 'Password must be at least 6 characters.',
    'authToggleToSignUp': 'New here? Create an account.',
    'authToggleToSignIn': 'Already have an account? Sign in.',
    'appleUnavailable': 'Apple Sign-In is not supported on this platform.',
    'signOutLabel': 'Sign out',
    'ownerLabel': 'Owner',
    'ownerDashboardTitle': 'Owner Dashboard',
    'aiChatTitle': 'AI Chat',
    'notificationNewRestaurantTitle': 'New restaurant opened',
    'notificationNewRestaurantBody': 'Check out the latest listing',
    'voiceSearchListening': 'Listening...',
    'voiceSearchStopped': 'Voice search stopped.',
    'voiceSearchUnavailable': 'Voice search is not available on this device.',
    'voiceSearchNoMatch': 'No speech detected. Try again.',
    'voiceSearchError': 'Voice search error: {error}',
    'accessibilityLabel': 'Accessibility',
    'textSizeLabel': 'Text size',
    'highContrastLabel': 'High contrast',
  };

  static const Map<String, String> _ruValues = {
    'appTitle': 'Гид по ресторанам Азербайджана',
    'languageLabel': 'Язык',
    'languageChanged': 'Язык изменён: {language}',
    'themeModeLabel': 'Тема',
    'themeLight': 'Светлая',
    'themeDark': 'Тёмная',
    'themeSystem': 'Системная',
    'languageAz': 'Азербайджанский',
    'languageEn': 'Английский',
    'languageRu': 'Русский',
    'languageTr': 'Турецкий (Азербайджан)',
    'loginTitle': 'Вход',
    'signOutLabel': 'Выйти',
  };

  static const Map<String, String> _trValues = {
    'appTitle': 'Azerbaycan Restoran Rehberi',
    'languageLabel': 'Dil',
    'languageChanged': 'Dil değiştirildi: {language}',
    'themeModeLabel': 'Tema',
    'themeLight': 'Açık',
    'themeDark': 'Koyu',
    'themeSystem': 'Sistem',
    'languageAz': 'Azerbaycanca',
    'languageEn': 'İngilizce',
    'languageRu': 'Rusça',
    'languageTr': 'Türkçe (Azerbaycan)',
    'loginTitle': 'Giriş',
    'signOutLabel': 'Çıkış',
  };

  static const Map<String, Map<String, String>> _localizedValues = {
    'az': _azValues,
    'en': _enValues,
    'ru': _ruValues,
    'tr': _trValues,
  };

  static String appTitle(Locale locale) {
    final map = _localizedValues[locale.languageCode];
    return map?['appTitle'] ?? _enValues['appTitle']!;
  }

  String translate(String key, {Map<String, String>? args}) {
    var text =
        _localizedValues[locale.languageCode]?[key] ??
        _enValues[key] ??
        _azValues[key] ??
        key;
    if (args != null) {
      args.forEach((name, value) {
        text = text.replaceAll('{$name}', value);
      });
    }
    return text;
  }

  static String languageKey(Locale locale) {
    switch (locale.languageCode) {
      case 'en':
        return 'languageEn';
      case 'ru':
        return 'languageRu';
      case 'tr':
        return 'languageTr';
      default:
        return 'languageAz';
    }
  }

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
    (supported) => supported.languageCode == locale.languageCode,
  );

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(AppLocalizations(locale));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
