import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:hotel_booking_app/core/network/app_client.dart';
import 'package:hotel_booking_app/core/storage/secure_token_storage.dart';

class FcmService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static StreamSubscription<String>? _tokenRefreshSubscription;

  static Future<void> requestPermission() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  static Future<String?> getToken() async {
    return await _messaging.getToken();
  }

  static Future<void> registerToken(int userId) async {
    final String? token = await getToken();
    if (token == null) {
      debugPrint('Không thể lấy FCM token để đăng ký.');
      return;
    }

    final String? accessToken =
        await SecureTokenStorage.instance.getAccessToken();
    if (accessToken == null || accessToken.isEmpty) {
      debugPrint('Thiếu access token để đăng ký thiết bị.');
      return;
    }

    final dio = ApiClient().dio;
    final deviceType = await SecureTokenStorage.instance.getOrCreateDeviceId();

    try {
      final response = await dio.post(
        'devices/register',
        data: {
          'fcmToken': token,
          'deviceType': deviceType,
          'platform': _resolvePlatform(),
          'userId': userId,
        },
      );

      final payload = response.data;
      final bool isSuccess =
          payload is Map<String, dynamic> && payload['success'] == true;
      final bool accepted =
          payload is Map<String, dynamic> && payload['data'] == true;

      if (!isSuccess || !accepted) {
        debugPrint('Server từ chối đăng ký FCM token.');
      }
    } on DioException catch (error) {
      debugPrint('Lỗi khi đăng ký token FCM: ${error.message}');
    } catch (error) {
      debugPrint('Lỗi không xác định khi đăng ký token FCM: $error');
    }
  }

  static void listenTokenRefresh(int userId) {
    _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = _messaging.onTokenRefresh.listen((
      newToken,
    ) async {
      final String? accessToken =
          await SecureTokenStorage.instance.getAccessToken();
      if (accessToken == null || accessToken.isEmpty) {
        return;
      }

      final dio = ApiClient().dio;
      final deviceType =
          await SecureTokenStorage.instance.getOrCreateDeviceId();

      try {
        await dio.post(
          'devices/refresh',
          data: {
            'fcmToken': newToken,
            'deviceType': deviceType,
            'platform': _resolvePlatform(),
            'userId': userId,
          },
        );
      } on DioException catch (error) {
        debugPrint('Lỗi khi cập nhật token FCM: ${error.message}');
      } catch (error) {
        debugPrint('Lỗi không xác định khi cập nhật token FCM: $error');
      }
    });
  }

  static void clearTokenRefreshListener() {
    _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = null;
  }

  static String _resolvePlatform() {
    if (kIsWeb) {
      return 'Web';
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.linux:
        return 'Linux';
      case TargetPlatform.fuchsia:
        return 'Fuchsia';
    }
  }
}
