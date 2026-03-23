import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'package:az_rest_guide/src/models/restaurant.dart';
import 'package:az_rest_guide/src/utils/app_exception.dart';

class CityVoiceSearchController {
  final SpeechToText _speech = SpeechToText();

  Future<void> stop() => _speech.stop();

  Future<void> dispose() => _speech.stop();

  Future<bool> initialize({
    required ValueChanged<String> onStatus,
    required ValueChanged<SpeechRecognitionError> onError,
  }) {
    return _speech.initialize(onStatus: onStatus, onError: onError);
  }

  Future<String> resolveLocale(Locale locale) async {
    final locales = await _speech.locales();
    final preferred = switch (locale.languageCode) {
      'ru' => 'ru_RU',
      'en' => 'en_US',
      'tr' => 'tr_TR',
      _ => 'az_AZ',
    };
    if (locales.any((item) => item.localeId == preferred)) {
      return preferred;
    }
    if (locales.any((item) => item.localeId == 'en_US')) {
      return 'en_US';
    }
    return locales.isNotEmpty ? locales.first.localeId : preferred;
  }

  Future<void> listen({
    required String localeId,
    required ValueChanged<SpeechRecognitionResult> onResult,
  }) {
    return _speech.listen(
      localeId: localeId,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.search,
      ),
      onResult: onResult,
    );
  }
}

class NearbyLocationService {
  const NearbyLocationService({this.radiusMeters = 5000.0});

  final double radiusMeters;

  Future<Position> determinePosition() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const AppException('Icaze verilmir');
    }
    return Geolocator.getCurrentPosition();
  }

  double? distanceFor(Position? currentPosition, Restaurant restaurant) {
    if (currentPosition == null ||
        restaurant.latitude == null ||
        restaurant.longitude == null) {
      return null;
    }
    return Geolocator.distanceBetween(
      currentPosition.latitude,
      currentPosition.longitude,
      restaurant.latitude!,
      restaurant.longitude!,
    );
  }

  List<Restaurant> nearbyRestaurants(
    List<Restaurant> restaurants,
    Position? currentPosition,
  ) {
    final candidate = restaurants
        .where((restaurant) => distanceFor(currentPosition, restaurant) != null)
        .map((restaurant) {
          final distance = distanceFor(currentPosition, restaurant)!;
          return MapEntry(restaurant, distance);
        })
        .where((entry) => entry.value <= radiusMeters)
        .toList();
    candidate.sort((a, b) => a.value.compareTo(b.value));
    return candidate.take(5).map((entry) => entry.key).toList();
  }

  String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.toStringAsFixed(0)} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }
}
