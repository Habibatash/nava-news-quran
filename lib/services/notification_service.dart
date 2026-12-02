import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  NotificationService._();
  static const _topic = 'nava_news';
  static const _enabledKey = 'nava_news_notifications_enabled';
  static const _channelId = 'nava_news';
  static const _channelName = 'NAVA News';
  static bool _initialized = false;
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();

  static bool get isAvailable => (Platform.isAndroid || Platform.isIOS) && _initialized;

  static Future<void> initialize() async {
    if ((!Platform.isAndroid && !Platform.isIOS) || _initialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _local.initialize(settings: settings);
    if (Platform.isAndroid) {
      final plugin = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await plugin?.createNotificationChannel(const AndroidNotificationChannel(
        _channelId, _channelName,
        description: 'Alerts when new stories are published in NAVA.',
        importance: Importance.high,
      ));
    } else {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: false, badge: false, sound: false,
      );
    }
    FirebaseMessaging.onMessage.listen(_showForegroundNotification);
    await _messaging.setAutoInitEnabled(true);
    _initialized = true;
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    final title = message.notification?.title ?? 'NAVA';
    final body = message.notification?.body ?? '';
    if (body.isEmpty) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId, _channelName,
        channelDescription: 'Alerts when new stories are published in NAVA.',
        importance: Importance.high, priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true, presentBadge: true, presentSound: true,
      ),
    );
    await _local.show(
      id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
      title: title, body: body, notificationDetails: details,
      payload: message.data['article_id']?.toString(),
    );
  }

  static Future<bool> isNewsNotificationsEnabled() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_enabledKey) ?? false;
  }

  static Future<bool> enableNewsNotifications() async {
    if (!isAvailable) return false;
    final authorization = await _messaging.requestPermission(
      alert: true, badge: true, sound: true, provisional: false,
    );
    final allowed =
        authorization.authorizationStatus == AuthorizationStatus.authorized ||
        authorization.authorizationStatus == AuthorizationStatus.provisional;
    if (!allowed) return false;

    // On Apple platforms, the APNs token may arrive shortly after the
    // permission prompt. Wait for it before calling other FCM APIs.
    if (Platform.isIOS) {
      String? apnsToken;
      for (var attempt = 0; attempt < 10; attempt++) {
        apnsToken = await _messaging.getAPNSToken();
        if (apnsToken != null && apnsToken.isNotEmpty) break;
        await Future.delayed(const Duration(milliseconds: 500));
      }
      if (apnsToken == null || apnsToken.isEmpty) return false;
    }

    await _messaging.subscribeToTopic(_topic);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_enabledKey, true);
    return true;
  }

  static Future<bool> disableNewsNotifications() async {
    if (!isAvailable) return false;
    await _messaging.unsubscribeFromTopic(_topic);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_enabledKey, false);
    return true;
  }
}

@pragma('vm:entry-point')
Future<void> navaFirebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}
