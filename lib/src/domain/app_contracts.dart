import 'package:firebase_auth/firebase_auth.dart';

import '../data/profile_analytics.dart';
import '../models/menu_item.dart';
import '../models/payment_record.dart';
import '../models/reservation_record.dart';
import '../models/reservation_request.dart';
import '../models/review.dart';
import '../models/restaurant.dart';
import '../data/restaurant_submission_store.dart';

abstract class AuthGateway {
  Stream<User?> get authStateChanges;
  User? get currentUser;

  Future<UserCredential> signInWithEmail(String email, String password);
  Future<UserCredential> createUserWithEmail(String email, String password);
  Future<bool> emailAccountExists(String email);
  Future<UserCredential> signInWithGoogle();
  Future<UserCredential> signInWithApple();
  Future<bool> isAppleSignInAvailable();
  Future<void> signOut();
}

abstract class RestaurantGateway {
  Future<List<Restaurant>> fetchAll();
  Future<List<Restaurant>> restaurantsByCity(String city);
  Future<List<RestaurantSubmission>> fetchAdminSubmissions();
  Future<String?> addSubmission(RestaurantSubmission submission);
  Future<void> approveSubmission({
    required RestaurantSubmission submission,
    required String reviewedBy,
  });
  Future<void> rejectSubmission({
    required RestaurantSubmission submission,
    required String reviewedBy,
    String note,
  });
  Future<void> setRestaurantActive({
    required String restaurantId,
    required bool isActive,
  });
  Future<String?> updateMenu(String restaurantId, List<MenuItem> menu);
  Future<String?> updateImages(String restaurantId, List<String> images);
  Future<String?> updateQrMenuUrl(String restaurantId, String qrMenuUrl);
  Future<String?> updatePriceRange(String restaurantId, String priceRange);
  Future<String?> updateAvailability(
    String restaurantId,
    Map<String, bool> availability,
  );
  Future<String?> submitReservation(ReservationRequest request);
  Future<List<ReservationRecord>> fetchReservations({
    int limit = 200,
    DateTime? startAfterCreatedAt,
  });
  Future<void> updateReservationStatus(String reservationId, String status);
  Future<String?> submitReview({
    required String restaurantId,
    required String reviewer,
    required String comment,
    required int rating,
    List<String> imageUrls,
    bool verifiedVisit,
    String verificationLabel,
    String reservationId,
  });
  Future<List<Review>> fetchRestaurantReviews({
    required String restaurantId,
    int limit,
    DateTime? startAfter,
  });
  Future<void> updateReviewReply({
    required String restaurantId,
    required DateTime reviewCreatedAt,
    required String reviewer,
    required String comment,
    required String ownerReply,
  });
  Future<void> updateSponsorship({
    required String restaurantId,
    required bool isSponsored,
    required String tier,
    String label,
  });
  Future<int> pendingSyncCount();
}

abstract class PaymentGateway {
  Future<PaymentRecord> payReservationDeposit({
    required String restaurantId,
    required String restaurantName,
    required double amount,
    required int guests,
  });

  Future<PaymentRecord> purchasePromotionPack({
    required String restaurantId,
    required String restaurantName,
    required String tier,
    required double amount,
  });

  Future<PaymentRecord> payFoodOrder({
    required String restaurantId,
    required String restaurantName,
    required double amount,
    required int itemCount,
    required String paymentMethod,
    required List<Map<String, dynamic>> items,
  });

  Future<List<PaymentRecord>> history();
  Future<void> updateFoodOrderStatus({
    required String paymentId,
    required String status,
  });
  Future<void> attachFoodOrderReview({
    required String paymentId,
    required Map<String, dynamic> reviewData,
  });
}

abstract class ProfileGateway {
  Future<ProfileMetrics> loadMetrics();
}
