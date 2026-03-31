import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/menu_item.dart';
import '../models/restaurant.dart';
import '../models/reservation_request.dart';
import '../utils/app_exception.dart';
import 'api_monitor_store.dart';
import 'restaurant_submission_store.dart';

const String kApiBaseUrl = String.fromEnvironment(
  'AZ_REST_API_URL',
  defaultValue: 'https://api.azrestguide.local/v1',
);

class ApiException implements Exception {
  final String message;

  ApiException(this.message);

  @override
  String toString() => 'ApiException: $message';
}

AppException _mapApiError(
  Object error, {
  String fallback = 'Server ilə əlaqə qurulmadı.',
}) {
  if (error is AppException) {
    return error;
  }
  if (error is ApiException) {
    return AppException(error.message);
  }
  if (error is http.ClientException) {
    return const AppException('Şəbəkə xətası baş verdi.');
  }
  if (error is FormatException) {
    return const AppException('Server cavabı oxunmadı.');
  }
  return AppException(fallback);
}

class RestApiClient {
  RestApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final ApiMonitorStore _monitor = ApiMonitorStore.instance;

  Future<List<Restaurant>> fetchRestaurants() async {
    final uri = Uri.parse('$kApiBaseUrl/restaurants');
    try {
      final response = await _client.get(uri);
      if (response.statusCode != 200) {
        await _monitor.logFailure('fetchRestaurants', 'Status ${response.statusCode}');
        throw ApiException('Server returned ${response.statusCode}');
      }
      await _monitor.logSuccess('fetchRestaurants', 'Status ${response.statusCode}');
      final List<dynamic> payload = json.decode(response.body) as List<dynamic>;
      return payload
          .map((entry) => Restaurant.fromJson(entry as Map<String, dynamic>))
          .toList();
    } catch (error) {
      await _monitor.logFailure('fetchRestaurants', error.toString());
      throw _mapApiError(error, fallback: 'Restoranlar yüklənmədi.');
    }
  }

  Future<List<Restaurant>> fetchRecommendations({
    String type = 'general',
    String? city,
    List<String>? favoriteIds,
  }) async {
    final queryParameters = <String, String>{
      'type': type,
      if (city != null && city.isNotEmpty) 'city': city,
      if (favoriteIds != null && favoriteIds.isNotEmpty)
        'favoriteIds': favoriteIds.join(','),
    };
    final uri = Uri.parse('$kApiBaseUrl/recommendations').replace(
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    try {
      final response = await _client.get(uri);
      if (response.statusCode != 200) {
        await _monitor.logFailure('fetchRecommendations', 'Status ${response.statusCode}');
        throw ApiException('Server returned ${response.statusCode}');
      }
      await _monitor.logSuccess('fetchRecommendations', 'Status ${response.statusCode}');
      final List<dynamic> payload = json.decode(response.body) as List<dynamic>;
      return payload
          .map((entry) => Restaurant.fromJson(entry as Map<String, dynamic>))
          .toList();
    } catch (error) {
      await _monitor.logFailure('fetchRecommendations', error.toString());
      throw _mapApiError(error, fallback: 'Tövsiyələr yüklənmədi.');
    }
  }

  Future<String?> submitRestaurant(RestaurantSubmission submission) async {
    final uri = Uri.parse('$kApiBaseUrl/restaurants/submissions');
    try {
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(submission.toJson()),
      );
      if (response.statusCode >= 400) {
        await _monitor.logFailure('submitRestaurant', 'Status ${response.statusCode}');
        throw ApiException('Server rejected submission (${response.statusCode})');
      }
      await _monitor.logSuccess('submitRestaurant', 'Status ${response.statusCode}');
      if (response.body.isEmpty) return null;
      try {
        final decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic> && decoded.containsKey('message')) {
          return decoded['message'] as String?;
        }
      } catch (_) {
        // ignore parse errors
      }
      return null;
    } catch (error) {
      await _monitor.logFailure('submitRestaurant', error.toString());
      throw _mapApiError(error, fallback: 'Göndəriş tamamlanmadı.');
    }
  }

  Future<String?> updateMenu(String restaurantId, List<MenuItem> menu) async {
    final uri = Uri.parse('$kApiBaseUrl/restaurants/$restaurantId/menu');
    try {
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'menu': menu.map((item) => item.toJson()).toList()}),
      );
      if (response.statusCode >= 400) {
        await _monitor.logFailure('updateMenu', 'Status ${response.statusCode}');
        throw ApiException('Menu yenilənmədi (${response.statusCode})');
      }
      await _monitor.logSuccess('updateMenu', 'Status ${response.statusCode}');
      return _extractMessage(response);
    } catch (error) {
      await _monitor.logFailure('updateMenu', error.toString());
      throw _mapApiError(error, fallback: 'Menyu yenilənmədi.');
    }
  }

  Future<String?> updatePriceRange(
    String restaurantId,
    String priceRange,
  ) async {
    final uri = Uri.parse('$kApiBaseUrl/restaurants/$restaurantId/price');
    try {
      final response = await _client.patch(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'priceRange': priceRange}),
      );
      if (response.statusCode >= 400) {
        await _monitor.logFailure('updatePriceRange', 'Status ${response.statusCode}');
        throw ApiException('Qiymət yenilənmədi (${response.statusCode})');
      }
      await _monitor.logSuccess('updatePriceRange', 'Status ${response.statusCode}');
      return _extractMessage(response);
    } catch (error) {
      await _monitor.logFailure('updatePriceRange', error.toString());
      throw _mapApiError(error, fallback: 'Qiymət aralığı yenilənmədi.');
    }
  }

  Future<String?> updateAvailability(
    String restaurantId,
    Map<String, bool> availability,
  ) async {
    final uri = Uri.parse(
      '$kApiBaseUrl/restaurants/$restaurantId/availability',
    );
    try {
      final response = await _client.patch(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'availability': availability}),
      );
      if (response.statusCode >= 400) {
        await _monitor.logFailure('updateAvailability', 'Status ${response.statusCode}');
        throw ApiException('Boş masa yenilənmədi (${response.statusCode})');
      }
      await _monitor.logSuccess('updateAvailability', 'Status ${response.statusCode}');
      return _extractMessage(response);
    } catch (error) {
      await _monitor.logFailure('updateAvailability', error.toString());
      throw _mapApiError(error, fallback: 'Boş masa saatları yenilənmədi.');
    }
  }

  Future<String?> updateImages(
    String restaurantId,
    List<String> images,
  ) async {
    final uri = Uri.parse('$kApiBaseUrl/restaurants/$restaurantId/images');
    try {
      final response = await _client.patch(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'images': images}),
      );
      if (response.statusCode >= 400) {
        await _monitor.logFailure('updateImages', 'Status ${response.statusCode}');
        throw ApiException('Şəkillər yenilənmədi (${response.statusCode})');
      }
      await _monitor.logSuccess('updateImages', 'Status ${response.statusCode}');
      return _extractMessage(response);
    } catch (error) {
      await _monitor.logFailure('updateImages', error.toString());
      throw _mapApiError(error, fallback: 'Şəkillər yenilənmədi.');
    }
  }

  Future<String?> updateQrMenuUrl(
    String restaurantId,
    String qrMenuUrl,
  ) async {
    final uri = Uri.parse('$kApiBaseUrl/restaurants/$restaurantId/qr-menu');
    try {
      final response = await _client.patch(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'qrMenuUrl': qrMenuUrl}),
      );
      if (response.statusCode >= 400) {
        await _monitor.logFailure('updateQrMenuUrl', 'Status ${response.statusCode}');
        throw ApiException('PDF link yenilenmedi (${response.statusCode})');
      }
      await _monitor.logSuccess('updateQrMenuUrl', 'Status ${response.statusCode}');
      return _extractMessage(response);
    } catch (error) {
      await _monitor.logFailure('updateQrMenuUrl', error.toString());
      throw _mapApiError(error, fallback: 'PDF link yenilenmedi.');
    }
  }

  Future<String?> submitReservation(ReservationRequest request) async {
    final uri = Uri.parse('$kApiBaseUrl/reservations');
    try {
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(request.toJson()),
      );
      if (response.statusCode >= 400) {
        await _monitor.logFailure('submitReservation', 'Status ${response.statusCode}');
        throw ApiException('Rezervasiya qəbul edilmədi (${response.statusCode})');
      }
      await _monitor.logSuccess('submitReservation', 'Status ${response.statusCode}');
      return _extractMessage(response);
    } catch (error) {
      await _monitor.logFailure('submitReservation', error.toString());
      throw _mapApiError(error, fallback: 'Rezervasiya tamamlanmadı.');
    }
  }

  Future<String?> submitReview(
    String restaurantId,
    String reviewer,
    String comment,
    int rating,
    List<String> imageUrls,
  ) async {
    final uri = Uri.parse('$kApiBaseUrl/restaurants/$restaurantId/reviews');
    try {
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'reviewer': reviewer,
          'comment': comment,
          'rating': rating,
          'imageUrls': imageUrls,
        }),
      );
      if (response.statusCode >= 400) {
        await _monitor.logFailure('submitReview', 'Status ${response.statusCode}');
        throw ApiException('Rəy göndərilmədi (${response.statusCode})');
      }
      await _monitor.logSuccess('submitReview', 'Status ${response.statusCode}');
      return _extractMessage(response);
    } catch (error) {
      await _monitor.logFailure('submitReview', error.toString());
      throw _mapApiError(error, fallback: 'Rəy göndərilmədi.');
    }
  }

  String? _extractMessage(http.Response response) {
    if (response.body.isEmpty) return null;
    try {
      final decoded = json.decode(response.body);
      if (decoded is Map<String, dynamic> && decoded.containsKey('message')) {
        return decoded['message'] as String?;
      }
    } catch (_) {
      // ignore parse errors
    }
    return null;
  }
}
