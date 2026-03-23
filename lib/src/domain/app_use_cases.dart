import 'app_contracts.dart';
import '../models/payment_record.dart';
import '../models/reservation_request.dart';
import '../models/review.dart';
import '../models/restaurant.dart';

class GetRestaurantsUseCase {
  const GetRestaurantsUseCase(this._gateway);

  final RestaurantGateway _gateway;

  Future<List<Restaurant>> call() => _gateway.fetchAll();
}

class SubmitReservationUseCase {
  const SubmitReservationUseCase(this._gateway);

  final RestaurantGateway _gateway;

  Future<String?> call(ReservationRequest request) {
    return _gateway.submitReservation(request);
  }
}

class SubmitReviewUseCase {
  const SubmitReviewUseCase(this._gateway);

  final RestaurantGateway _gateway;

  Future<String?> call({
    required String restaurantId,
    required String reviewer,
    required String comment,
    required int rating,
    List<String> imageUrls = const [],
    bool verifiedVisit = false,
    String verificationLabel = '',
    String reservationId = '',
  }) {
    return _gateway.submitReview(
      restaurantId: restaurantId,
      reviewer: reviewer,
      comment: comment,
      rating: rating,
      imageUrls: imageUrls,
      verifiedVisit: verifiedVisit,
      verificationLabel: verificationLabel,
      reservationId: reservationId,
    );
  }
}

class GetRestaurantReviewsUseCase {
  const GetRestaurantReviewsUseCase(this._gateway);

  final RestaurantGateway _gateway;

  Future<List<Review>> call({
    required String restaurantId,
    int limit = 20,
    DateTime? startAfter,
  }) {
    return _gateway.fetchRestaurantReviews(
      restaurantId: restaurantId,
      limit: limit,
      startAfter: startAfter,
    );
  }
}

class SignInWithEmailUseCase {
  const SignInWithEmailUseCase(this._gateway);

  final AuthGateway _gateway;

  Future<void> call(String email, String password) async {
    await _gateway.signInWithEmail(email, password);
  }
}

class CreateAccountUseCase {
  const CreateAccountUseCase(this._gateway);

  final AuthGateway _gateway;

  Future<void> call(String email, String password) async {
    await _gateway.createUserWithEmail(email, password);
  }
}

class SignOutUseCase {
  const SignOutUseCase(this._gateway);

  final AuthGateway _gateway;

  Future<void> call() => _gateway.signOut();
}

class PayReservationDepositUseCase {
  const PayReservationDepositUseCase(this._gateway);

  final PaymentGateway _gateway;

  Future<PaymentRecord> call({
    required String restaurantId,
    required String restaurantName,
    required double amount,
    required int guests,
  }) {
    return _gateway.payReservationDeposit(
      restaurantId: restaurantId,
      restaurantName: restaurantName,
      amount: amount,
      guests: guests,
    );
  }
}
