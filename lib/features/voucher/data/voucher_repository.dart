import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_booking_app/features/auth/providers/auth_providers.dart';
import 'package:hotel_booking_app/features/voucher/data/voucher_wallet_model.dart';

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

  Future<List<UserVoucherWalletItem>> getMyVoucherWallet({
    int? accommodationId,
    double? orderAmount,
  }) async {
    final res = await _dio.get(
      'vouchers/wallet',
      queryParameters: {
        if (accommodationId != null) 'accommodationId': accommodationId,
        if (orderAmount != null) 'orderAmount': orderAmount,
      },
    );
    final raw = res.data is Map ? res.data['data'] : null;
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(UserVoucherWalletItem.fromJson)
          .toList();
    }
    return const [];
  }

  Future<UserVoucherWalletItem> saveVoucherToWallet(String code) async {
    final res = await _dio.post(
      'vouchers/wallet/save',
      data: {'code': code.trim()},
    );
    final data = res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
    if (data == null) {
      throw Exception('Không thể lưu mã khuyến mãi vào ví.');
    }
    return UserVoucherWalletItem.fromJson(data);
  }
}

final voucherRepositoryProvider = Provider<VoucherRepository>(
  (ref) => VoucherRepository(ref.watch(dioProvider)),
);
