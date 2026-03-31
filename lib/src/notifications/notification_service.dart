import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('FCM background message received: ${message.messageId}');
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final StreamController<RemoteMessage> _messageController =
      StreamController<RemoteMessage>.broadcast();
  final StreamController<String> _tokenController =
      StreamController<String>.broadcast();

  bool _initialized = false;
  Future<void>? _initializationFuture;
  String? _lastToken;

  Stream<RemoteMessage> get onMessage => _messageController.stream;
  Stream<String> get onTokenChanged => _tokenController.stream;
  String? get lastToken => _lastToken;
  bool get supportsPushToken => !kIsWeb;
  bool get supportsLocalPreview => !kIsWeb;

  Future<void> initialize() async {
    if (_initialized) return;
    _initializationFuture ??= _initializeImpl();
    await _initializationFuture;
  }

  Future<void> _initializeImpl() async {
    if (kIsWeb) {
      debugPrint(
        'FCM: Web targets skip Firebase Messaging to avoid service worker setup.',
      );
      _initialized = true;
      return;
    }

    try {
      await _initializeLocalNotifications();
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      final permission = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: true,
      );
      if (permission.authorizationStatus != AuthorizationStatus.denied) {
        await _messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
        FirebaseMessaging.onMessage.listen(_handleMessage);
        FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);
      }
      final token = await _messaging.getToken();
      if (token != null) {
        _publishToken(token);
      }
      FirebaseMessaging.instance.onTokenRefresh.listen(_publishToken);
      await _messaging.subscribeToTopic('new-restaurants');
    } catch (error, stackTrace) {
      debugPrint('FCM initialization error: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _initialized = true;
    }
  }

  Future<void> _initializeLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _localNotifications.initialize(settings);

    final androidImplementation = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidImplementation?.requestNotificationsPermission();

    final iosImplementation = _localNotifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
    await iosImplementation?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  void _publishToken(String token) {
    _lastToken = token;
    unawaited(_persistToken(token));
    if (_tokenController.isClosed) return;
    _tokenController.add(token);
    debugPrint('FCM token ready: $token');
  }

  Future<void> _persistToken(String token) async {
    final user = _auth.currentUser;
    if (user == null || token.isEmpty) return;
    try {
      await _firestore.collection('users').doc(user.uid).set({
        'fcmToken': token,
        'pushEnabled': true,
        'pushTokenUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error, stackTrace) {
      debugPrint('FCM token persist error: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  void _handleMessage(RemoteMessage message) {
    if (_messageController.isClosed) return;
    _messageController.add(message);
    final notification = message.notification;
    final title =
        notification?.title ?? message.data['title']?.toString() ?? 'Yeni bildiris';
    final body = notification?.body ?? message.data['body']?.toString() ?? '';
    unawaited(showLocalNotification(title: title, body: body));
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    await initialize();
    if (kIsWeb) {
      debugPrint('Local notification preview is not supported on web: $title');
      return;
    }
    const androidDetails = AndroidNotificationDetails(
      'new_restaurants_channel',
      'New Restaurants',
      channelDescription: 'Notifications for new restaurants and updates',
      importance: Importance.max,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
    );
  }

  Future<void> showNewRestaurantNotification({
    required String city,
    required String restaurantName,
  }) async {
    await showLocalNotification(
      title: 'Yeni restoran acildi',
      body: '$city seherinde $restaurantName kataloqa elave olundu.',
    );
  }

  Future<void> showSubmissionDecisionNotification({
    required String restaurantName,
    required bool approved,
  }) async {
    await showLocalNotification(
      title: approved ? 'Gonderis tesdiqlendi' : 'Gonderis redd edildi',
      body: approved
          ? '$restaurantName admin panelde tesdiqlendi.'
          : '$restaurantName gonderisi admin panelde redd edildi.',
    );
  }

  Future<void> showAdminInboxNotification({
    required String title,
    required String body,
  }) async {
    await showLocalNotification(title: title, body: body);
  }

  Future<void> showReservationStatusNotification({
    required String restaurantName,
    required String status,
  }) async {
    final normalized = status.toLowerCase();
    final title = normalized == 'confirmed'
        ? 'Rezervasiya tesdiqlendi'
        : normalized == 'cancelled'
        ? 'Rezervasiya legv edildi'
        : 'Rezervasiya yenilendi';
    final body = normalized == 'confirmed'
        ? '$restaurantName ucun rezervasiya tesdiqlendi.'
        : normalized == 'cancelled'
        ? '$restaurantName ucun rezervasiya legv edildi.'
        : '$restaurantName ucun rezervasiya statusu: $status';
    await showLocalNotification(title: title, body: body);
  }

  Future<void> showLoyaltyNotification({
    required String action,
    required int points,
  }) async {
    await showLocalNotification(
      title: 'Bonus qazandiniz',
      body: '$action ucun +$points xal elave olundu.',
    );
  }

  Future<void> showNearbyCampaignNotification({
    required String restaurantName,
    required String campaignTitle,
  }) async {
    await showLocalNotification(
      title: 'Yaxinliqda kampaniya',
      body: '$restaurantName: $campaignTitle',
    );
  }

  Future<void> showUpcomingReservationReminder({
    required String restaurantName,
    required String scheduledLabel,
  }) async {
    await showLocalNotification(
      title: 'Upcoming reservation',
      body: '$restaurantName - $scheduledLabel',
    );
  }

  Future<void> showSponsoredSpotlightNotification({
    required String restaurantName,
    required String label,
  }) async {
    await showLocalNotification(
      title: 'Sponsored spotlight',
      body: '$restaurantName - $label',
    );
  }

  Future<String?> getToken() async {
    if (kIsWeb) {
      return _lastToken;
    }
    final token = await _messaging.getToken();
    if (token != null) {
      _publishToken(token);
    }
    return token;
  }

  Future<void> dispose() async {
    await _messageController.close();
    await _tokenController.close();
  }
}
