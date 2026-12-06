import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:hotel_booking_app/core/storage/secure_token_storage.dart';
import 'package:hotel_booking_app/data/service/auth_service.dart';
import 'package:hotel_booking_app/fcm_initializer.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppState extends ChangeNotifier {
  AppState._internal();

  static final AppState instance = AppState._internal();

  String? _token;

  String? get token => _token;

  bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  bool _initialized = false;
  bool get initialized => _initialized;

  bool _fcmInitialized = false;

  Future<void> loadToken() async {
    // Dọn token plaintext cũ trong SharedPreferences nếu còn sót từ bản cũ
    final pref = await SharedPreferences.getInstance();
    if (pref.containsKey('access_token')) {
      await pref.remove('access_token');
    }

    _token = await SecureTokenStorage.instance.getAccessToken();
    final int? userId = await SecureTokenStorage.instance.getUserId();

    if (!_fcmInitialized && isLoggedIn) {
      await FcmInitializer.init(userId: userId);
      _fcmInitialized = true;
    }
    _initialized = true;
    notifyListeners();
  }

  void updateInMemoryToken(String newToken) {
    _token = newToken;
    notifyListeners();
  }

  Future<void> logIn(
    String token,
    int? userId, {
    String? refreshToken,
  }) async {
    _token = token;
    await SecureTokenStorage.instance.saveSession(
      accessToken: token,
      refreshToken: refreshToken,
      userId: userId,
    );

    if (userId != null) {
      await FcmInitializer.init(userId: userId);
      _fcmInitialized = true;
    }

    notifyListeners();
  }

  Future<void> logOut({bool notifyServer = true}) async {
    if (notifyServer) {
      try {
        final String? refreshToken =
            await SecureTokenStorage.instance.getRefreshToken();
        await AuthService().logout(refreshToken: refreshToken);
      } catch (_) {
        // Nếu mất mạng hoặc phiên đã hết hạn trên server, vẫn xóa sạch cục bộ
      }
    }

    _token = null;
    await SecureTokenStorage.instance.clearSession();

    // Đăng xuất sạch Firebase & GoogleSignIn để tránh dính tài khoản cũ khi chuyển user
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}

    final pref = await SharedPreferences.getInstance();
    await pref.remove('access_token');
    await pref.remove('user_id');

    FcmInitializer.clearUser();
    _fcmInitialized = false;

    notifyListeners();
  }
}
