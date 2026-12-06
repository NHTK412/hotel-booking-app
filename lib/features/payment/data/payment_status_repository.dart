import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_booking_app/features/auth/providers/auth_providers.dart';

class PaymentStatusRepository {
  final Dio _dio;
  PaymentStatusRepository(this._dio);

  Future<Response<dynamic>> getBookingPaymentStatus(int bookingId) {
    return _dio.get('payments/bookings/$bookingId/status');
  }
}

final paymentStatusRepositoryProvider = Provider<PaymentStatusRepository>(
  (ref) => PaymentStatusRepository(ref.watch(dioProvider)),
);
