import 'package:cloud_functions/cloud_functions.dart';

import '../domain/app_contracts.dart';
import '../models/payment_record.dart';
import 'offline_sync_store.dart';
import 'payment_store.dart';

class PaymentService implements PaymentGateway {
  PaymentService._();

  static final PaymentService instance = PaymentService._();

  final PaymentStore _store = PaymentStore.instance;
  final OfflineSyncStore _offlineSyncStore = OfflineSyncStore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  @override
  Future<PaymentRecord> payReservationDeposit({
    required String restaurantId,
    required String restaurantName,
    required double amount,
    required int guests,
  }) async {
    try {
      final callable = _functions.httpsCallable('createReservationPaymentIntent');
      final response = await callable.call(<String, dynamic>{
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'amount': amount,
        'guests': guests,
      });
      final data = Map<String, dynamic>.from(response.data as Map);
      final record = PaymentRecord(
        id: (data['paymentId'] as String?) ??
            'payment_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Reservation deposit • $restaurantName',
        amount: amount,
        currency: 'AZN',
        type: 'reservation_deposit',
        status: data['demoMode'] == true ? 'demo_paid' : 'pending',
        createdAt: DateTime.now(),
        reference: restaurantId,
        metadata: {
          'restaurantId': restaurantId,
          'restaurantName': restaurantName,
          'guests': guests,
          'demoMode': data['demoMode'] == true,
          if (data['clientSecret'] != null) 'clientSecret': data['clientSecret'],
          'source': 'cloud',
        },
      );
      await _store.add(record);
      return record;
    } catch (_) {
      final record = PaymentRecord(
        id: 'payment_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Reservation deposit • $restaurantName',
        amount: amount,
        currency: 'AZN',
        type: 'reservation_deposit',
        status: 'paid',
        createdAt: DateTime.now(),
        reference: restaurantId,
        metadata: {
          'restaurantId': restaurantId,
          'restaurantName': restaurantName,
          'guests': guests,
          'fallback': true,
          'source': 'local',
        },
      );
      await _store.add(record);
      await _offlineSyncStore.enqueue(
        type: 'payment',
        payload: record.toJson(),
      );
      return record;
    }
  }

  @override
  Future<PaymentRecord> purchasePromotionPack({
    required String restaurantId,
    required String restaurantName,
    required String tier,
    required double amount,
  }) async {
    try {
      final callable = _functions.httpsCallable('purchasePromotionPack');
      final response = await callable.call(<String, dynamic>{
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'tier': tier,
      });
      final data = Map<String, dynamic>.from(response.data as Map);
      final record = PaymentRecord(
        id: (data['paymentId'] as String?) ??
            'promotion_${DateTime.now().millisecondsSinceEpoch}',
        title: '$tier promotion • $restaurantName',
        amount: amount,
        currency: 'AZN',
        type: 'promotion_pack',
        status: data['demoMode'] == true ? 'demo_paid' : 'pending',
        createdAt: DateTime.now(),
        reference: restaurantId,
        metadata: {
          'restaurantId': restaurantId,
          'restaurantName': restaurantName,
          'tier': tier,
          'demoMode': data['demoMode'] == true,
          if (data['clientSecret'] != null) 'clientSecret': data['clientSecret'],
          'source': 'cloud',
        },
      );
      await _store.add(record);
      return record;
    } catch (_) {
      final record = PaymentRecord(
        id: 'promotion_${DateTime.now().millisecondsSinceEpoch}',
        title: '$tier promotion • $restaurantName',
        amount: amount,
        currency: 'AZN',
        type: 'promotion_pack',
        status: 'paid',
        createdAt: DateTime.now(),
        reference: restaurantId,
        metadata: {
          'restaurantId': restaurantId,
          'restaurantName': restaurantName,
          'tier': tier,
          'fallback': true,
          'source': 'local',
        },
      );
      await _store.add(record);
      await _offlineSyncStore.enqueue(
        type: 'promotion_payment',
        payload: record.toJson(),
      );
      return record;
    }
  }

  @override
  Future<List<PaymentRecord>> history() => _store.load();
}
