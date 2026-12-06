import 'package:dio/dio.dart';
import 'package:hotel_booking_app/config/app_config.dart';
import 'package:hotel_booking_app/core/interceptor/auth_interceptor.dart';
import 'package:hotel_booking_app/core/interceptor/connectivity_interceptor.dart';
import 'package:hotel_booking_app/core/interceptor/safe_logging_interceptor.dart';

class ApiClient {
  static final ApiClient _singleton = ApiClient._internal();

  factory ApiClient() => _singleton;

  late final Dio dio;

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(milliseconds: AppConfig.connectTimeoutMs),
        receiveTimeout: const Duration(milliseconds: AppConfig.receiveTimeoutMs),
        headers: {
          'Content-Type': 'application/json',
          'X-Client-Platform': 'MOBILE',
        },
      ),
    );
    dio.interceptors.addAll([
      ConnectivityInterceptor(),
      AuthInterceptor(dio),
      SafeLoggingInterceptor(),
    ]);
  }
}
