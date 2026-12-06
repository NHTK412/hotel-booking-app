import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_booking_app/features/auth/providers/auth_providers.dart';

class VoucherRepository {
  final Dio _dio;
  VoucherRepository(this._dio);

  Future<Response<dynamic>> listAvailableVouchers({
    int? accommodationId,
    int page = 0,
    int size = 10,
  }) {
    return _dio.get(
      'vouchers',
      queryParameters: {
        if (accommodationId != null) 'accommodationId': accommodationId,
        'page': page,
        'size': size,
      },
    );
  }

  Future<Response<dynamic>> validateVoucher({
    required String code,
    required int accommodationId,
    required double orderAmount,
  }) {
    return _dio.post(
      'vouchers/validate',
      data: {
        'code': code,
        'accommodationId': accommodationId,
        'orderAmount': orderAmount,
      },
    );
  }
}

final voucherRepositoryProvider = Provider<VoucherRepository>(
  (ref) => VoucherRepository(ref.watch(dioProvider)),
);
