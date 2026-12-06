import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';

class ConnectivityInterceptor extends Interceptor {
  final Connectivity _connectivity;

  ConnectivityInterceptor({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final results = await _connectivity.checkConnectivity();
      final isOffline =
          results.isEmpty || results.every((r) => r == ConnectivityResult.none);
      if (isOffline) {
        return handler.reject(
          DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
            message: 'Không có kết nối mạng. Vui lòng kiểm tra Wi-Fi hoặc 4G/5G.',
          ),
        );
      }
    } catch (_) {
      // Nếu plugin connectivity không khả dụng trên môi trường test, cho qua request
    }
    handler.next(options);
  }
}
