import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

class SecureTokenStorage {
  SecureTokenStorage._();
  static final SecureTokenStorage instance = SecureTokenStorage._();

  static const _accessTokenKey = 'hb_access_token';
  static const _refreshTokenKey = 'hb_refresh_token';
  static const _userIdKey = 'hb_user_id';
  static const _deviceIdKey = 'hb_device_id';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
    int? userId,
  }) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    }
    if (userId != null) {
      await _storage.write(key: _userIdKey, value: userId.toString());
    }
  }

  Future<String?> getAccessToken() => _storage.read(key: _accessTokenKey);

  Future<String?> getRefreshToken() => _storage.read(key: _refreshTokenKey);

  Future<int?> getUserId() async {
    final raw = await _storage.read(key: _userIdKey);
    return raw != null ? int.tryParse(raw) : null;
  }

  Future<String> getOrCreateDeviceId() async {
    String? devId = await _storage.read(key: _deviceIdKey);
    if (devId == null || devId.isEmpty) {
      devId = 'mobile-${const Uuid().v4()}';
      await _storage.write(key: _deviceIdKey, value: devId);
    }
    return devId;
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _userIdKey);
  }
}
