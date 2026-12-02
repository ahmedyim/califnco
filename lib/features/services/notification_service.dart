import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final _messaging = FirebaseMessaging.instance;
  static final _local = FlutterLocalNotificationsPlugin();
  static bool _listening = false;
  static String? _uid;

  /// Sets up notifications, saves this device's token to the user's profile,
  /// and shows a banner for messages that arrive while the app is open.
  /// Call once after login. Safe to call again.
  static Future<void> init(String uid) async {
    debugPrint('NotificationService.init for $uid');
    if (kIsWeb) return; // Web push needs extra setup; Android is required.

    _uid = uid;

    // 1. Permission and token first, so a plugin error can't block them.
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      debugPrint('Notification permission: ${settings.authorizationStatus}');

      final token = await _messaging.getToken();
      debugPrint('FCM token: $token');
      if (token != null) {
        await _saveToken(uid, token);
        debugPrint('FCM token saved to users/$uid');
      }
    } catch (e) {
      debugPrint('FCM token step failed: $e');
    }

    // 2. Local banner setup, isolated from the token step.
    try {
      await _setupLocal();
    } catch (e) {
      debugPrint('Local notification setup failed: $e');
    }

    // 3. Listeners, added only once.
    if (_listening) return;
    _listening = true;

    // Save the new token if Firebase rotates it (uses the latest signed-in uid).
    _messaging.onTokenRefresh.listen((newToken) async {
      final currentUid = _uid;
      if (currentUid == null) return;
      try {
        await _saveToken(currentUid, newToken);
      } catch (e) {
        debugPrint('Token refresh save failed: $e');
      }
    });

    // Show a banner when a message arrives while the app is open.
    FirebaseMessaging.onMessage.listen(_showLocal);
  }

  static Future<void> _saveToken(String uid, String token) {
    return FirebaseFirestore.instance.collection('users').doc(uid).set({
      'fcmToken': token,
    }, SetOptions(merge: true));
  }

  static Future<void> _setupLocal() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _local.initialize(
      settings: const InitializationSettings(android: android),
    );
    const channel = AndroidNotificationChannel(
      'califnco_orders',
      'Order updates',
      description: 'Order and service status updates',
      importance: Importance.high,
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  static Future<void> _showLocal(RemoteMessage message) async {
    final title = message.notification?.title ?? 'Califnco';
    final body = message.notification?.body ?? '';
    await _local.show(
      id: message.hashCode,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'califnco_orders',
          'Order updates',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
