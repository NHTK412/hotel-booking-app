import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:hotel_booking_app/core/storage/secure_token_storage.dart';
import 'package:hotel_booking_app/data/service/fcm_service.dart';

class FcmInitializer {
  static bool _appConfigured = false;
  static int? _lastRegisteredUserId;

  static Future<void> init({int? userId}) async {
    final resolvedUserId =
        userId ?? await SecureTokenStorage.instance.getUserId();

    if (!_appConfigured) {
      await _configureAppLevel();
    }

    if (resolvedUserId == null) {
      return;
    }

    if (_lastRegisteredUserId == resolvedUserId) {
      return;
    }

    await FcmService.registerToken(resolvedUserId);
    FcmService.listenTokenRefresh(resolvedUserId);
    _lastRegisteredUserId = resolvedUserId;
  }

  static Future<void> _configureAppLevel() async {
    await FcmService.requestPermission();

    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('FCM FOREGROUND: ${message.notification?.title}');
    });

    _appConfigured = true;
  }

  static void clearUser() {
    _lastRegisteredUserId = null;
    FcmService.clearTokenRefreshListener();
  }
}
