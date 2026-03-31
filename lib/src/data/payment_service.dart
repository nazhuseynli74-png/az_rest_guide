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
        title: 'Reservation deposit - $restaurantName',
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
        title: 'Reservation deposit - $restaurantName',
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
        title: '$tier promotion - $restaurantName',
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
        title: '$tier promotion - $restaurantName',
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
  Future<PaymentRecord> payFoodOrder({
    required String restaurantId,
    required String restaurantName,
    required double amount,
    required int itemCount,
    required String paymentMethod,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      final callable = _functions.httpsCallable('createFoodOrderPaymentIntent');
      final response = await callable.call(<String, dynamic>{
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
        'amount': amount,
        'itemCount': itemCount,
        'paymentMethod': paymentMethod,
        'items': items,
      });
      final data = Map<String, dynamic>.from(response.data as Map);
      final record = PaymentRecord(
        id: (data['paymentId'] as String?) ??
            'food_order_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Food order - $restaurantName',
        amount: amount,
        currency: 'AZN',
        type: 'food_order',
        status: data['demoMode'] == true ? 'demo_paid' : 'pending',
        createdAt: DateTime.now(),
        reference: restaurantId,
        metadata: {
          'restaurantId': restaurantId,
          'restaurantName': restaurantName,
          'itemCount': itemCount,
          'paymentMethod': paymentMethod,
          'items': items,
          'statusHistory': [
            {
              'status': data['demoMode'] == true ? 'demo_paid' : 'pending',
              'label': data['demoMode'] == true ? 'Confirmed' : 'Pending',
              'updatedAt': DateTime.now().toIso8601String(),
            },
          ],
          'supportThreadOpen': false,
          'demoMode': data['demoMode'] == true,
          if (data['clientSecret'] != null) 'clientSecret': data['clientSecret'],
          'source': 'cloud',
        },
      );
      await _store.add(record);
      return record;
    } catch (_) {
      final record = PaymentRecord(
        id: 'food_order_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Food order - $restaurantName',
        amount: amount,
        currency: 'AZN',
        type: 'food_order',
        status: 'pending',
        createdAt: DateTime.now(),
        reference: restaurantId,
        metadata: {
          'restaurantId': restaurantId,
          'restaurantName': restaurantName,
          'itemCount': itemCount,
          'paymentMethod': paymentMethod,
          'items': items,
          'statusHistory': [
            {
              'status': 'pending',
              'label': 'Pending',
              'updatedAt': DateTime.now().toIso8601String(),
            },
          ],
          'supportThreadOpen': false,
          'fallback': true,
          'queuedForSync': true,
          'source': 'local',
        },
      );
      await _store.add(record);
      await _offlineSyncStore.enqueue(
        type: 'food_order_payment',
        payload: record.toJson(),
      );
      return record;
    }
  }

  @override
  Future<List<PaymentRecord>> history() => _store.load();

  @override
  Future<void> updateFoodOrderStatus({
    required String paymentId,
    required String status,
  }) async {
    final payments = await _store.load();
    final index = payments.indexWhere((entry) => entry.id == paymentId);
    if (index == -1) return;
    final current = payments[index];
    final metadata = Map<String, dynamic>.from(current.metadata);
    final history = (metadata['statusHistory'] as List?)
            ?.map((entry) => Map<String, dynamic>.from(entry as Map))
            .toList() ??
        <Map<String, dynamic>>[];
    history.add({
      'status': status,
      'label': _statusLabel(status),
      'updatedAt': DateTime.now().toIso8601String(),
    });
    metadata['statusHistory'] = history;
    metadata['lastStatusUpdatedAt'] = DateTime.now().toIso8601String();
    metadata['eta'] = _etaForStatus(status);
    metadata['trackingRoute'] = _trackingRouteForStatus(status);
    await _store.update(current.copyWith(status: status, metadata: metadata));
  }

  @override
  Future<void> attachFoodOrderReview({
    required String paymentId,
    required Map<String, dynamic> reviewData,
  }) async {
    final payments = await _store.load();
    final index = payments.indexWhere((entry) => entry.id == paymentId);
    if (index == -1) return;
    final current = payments[index];
    final metadata = Map<String, dynamic>.from(current.metadata);
    metadata['reviewSubmitted'] = true;
    metadata['review'] = reviewData;
    await _store.update(current.copyWith(metadata: metadata));
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'paid':
      case 'demo_paid':
        return 'Confirmed';
      case 'processing':
        return 'Preparing';
      case 'on_the_way':
        return 'On the way';
      case 'completed':
        return 'Delivered';
      case 'canceled':
      case 'cancelled':
        return 'Canceled';
      default:
        return status;
    }
  }

  String _etaForStatus(String status) {
    switch (status) {
      case 'processing':
        return '10-18 min';
      case 'on_the_way':
        return '6-12 min';
      case 'completed':
        return 'Delivered';
      case 'canceled':
      case 'cancelled':
        return 'Canceled';
      default:
        return '15-25 min';
    }
  }

  List<Map<String, double>> _trackingRouteForStatus(String status) {
    switch (status) {
      case 'on_the_way':
        return const [
          {'x': 0.12, 'y': 0.72},
          {'x': 0.28, 'y': 0.58},
          {'x': 0.56, 'y': 0.48},
          {'x': 0.82, 'y': 0.29},
        ];
      case 'completed':
        return const [
          {'x': 0.12, 'y': 0.72},
          {'x': 0.28, 'y': 0.58},
          {'x': 0.56, 'y': 0.48},
          {'x': 0.86, 'y': 0.23},
        ];
      default:
        return const [
          {'x': 0.12, 'y': 0.72},
          {'x': 0.24, 'y': 0.66},
          {'x': 0.42, 'y': 0.56},
        ];
    }
  }
}
