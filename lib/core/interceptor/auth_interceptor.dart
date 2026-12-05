import 'package:dio/dio.dart';
import 'package:hotel_booking_app/app_state.dart';
import 'package:hotel_booking_app/config/app_config.dart';
import 'package:hotel_booking_app/core/storage/secure_token_storage.dart';

class AuthInterceptor extends QueuedInterceptor {
  final Dio _mainDio;

  AuthInterceptor(this._mainDio);

  bool _isPublicAuthPath(String path) {
    return path.contains('auth/login') ||
        path.contains('auth/register') ||
        path.contains('auth/oauth') ||
        path.contains('auth/send-otp') ||
        path.contains('auth/verify-otp') ||
        path.contains('auth/reset-password') ||
        path.contains('auth/refresh-token');
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final deviceId = await SecureTokenStorage.instance.getOrCreateDeviceId();
    options.headers['X-Client-Platform'] = 'MOBILE';
    options.headers['X-Device-Id'] = deviceId;

    if (!_isPublicAuthPath(options.path)) {
      final String? accessToken = await SecureTokenStorage.instance.getAccessToken();
      if (accessToken != null && accessToken.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $accessToken';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final RequestOptions req = err.requestOptions;
    final bool alreadyRetried = req.extra['_retried'] == true;

    if (err.response?.statusCode == 401 &&
        !alreadyRetried &&
        !_isPublicAuthPath(req.path) &&
        !req.path.contains('auth/logout')) {
      final String? refreshToken = await SecureTokenStorage.instance.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        try {
          final deviceId = await SecureTokenStorage.instance.getOrCreateDeviceId();
          final refreshDio = Dio(
            BaseOptions(
              baseUrl: AppConfig.baseUrl,
              connectTimeout: const Duration(milliseconds: AppConfig.connectTimeoutMs),
              receiveTimeout: const Duration(milliseconds: AppConfig.receiveTimeoutMs),
              headers: {
                'Content-Type': 'application/json',
                'X-Client-Platform': 'MOBILE',
                'X-Device-Id': deviceId,
              },
            ),
          );

          final refreshRes = await refreshDio.post(
            'auth/refresh-token',
            data: {'refreshToken': refreshToken},
          );

          final data = refreshRes.data is Map ? refreshRes.data['data'] : null;
          final String? newAccess = data is Map ? data['accessToken'] as String? : null;
          final String? newRefresh = data is Map ? data['refreshToken'] as String? : null;

          if (newAccess != null && newAccess.isNotEmpty) {
            await SecureTokenStorage.instance.saveSession(
              accessToken: newAccess,
              refreshToken: newRefresh,
            );
            AppState.instance.updateInMemoryToken(newAccess);

            req.extra['_retried'] = true;
            req.headers['Authorization'] = 'Bearer $newAccess';
            final retryResponse = await _mainDio.fetch(req);
            return handler.resolve(retryResponse);
          }
        } catch (_) {
          // Refresh thất bại -> thu hồi phiên cục bộ
        }
      }

      await AppState.instance.logOut(notifyServer: false);
    }

    super.onError(err, handler);
  }
}
