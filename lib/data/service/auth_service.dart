import 'package:dio/dio.dart';
import 'package:hotel_booking_app/core/network/app_client.dart';
import 'package:hotel_booking_app/data/model/auth/auth_login.dart';
import 'package:hotel_booking_app/data/model/auth/auth_resgister.dart';
import 'package:hotel_booking_app/data/model/auth/oauth_login.dart';

class AuthService {
  final Dio dio = ApiClient().dio;

  Future<Response> login(AuthLogin authLogin) async {
    return dio.post('auth/login', data: authLogin.toJson());
  }

  Future<Response> oauthLogin(OAuthLogin oauthLogin) async {
    return dio.post('auth/oauth', data: oauthLogin.toJson());
  }

  Future<Response> register(AuthRegister authRegister) async {
    return dio.post('auth/register', data: authRegister.toJson());
  }

  Future<Response> sendOtp(String email, {String? purpose}) async {
    return dio.post(
      'auth/send-otp',
      data: {
        'email': email,
        if (purpose != null && purpose.isNotEmpty) 'purpose': purpose,
      },
    );
  }

  Future<Response> verifyOtp(String email, String otp) async {
    return dio.post(
      'auth/verify-otp',
      data: {'email': email, 'otp': otp},
    );
  }

  Future<Response> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    return dio.post(
      'auth/reset-password',
      data: {
        'resetToken': resetToken,
        'newPassword': newPassword,
      },
    );
  }

  Future<Response> logout({String? refreshToken}) async {
    return dio.post(
      'auth/logout',
      data: {
        if (refreshToken != null && refreshToken.isNotEmpty)
          'refreshToken': refreshToken,
      },
    );
  }

  Future<Response> logoutAll() async {
    return dio.post('auth/logout-all');
  }
}
