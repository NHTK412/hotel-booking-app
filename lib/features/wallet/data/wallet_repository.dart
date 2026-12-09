import 'package:dio/dio.dart';
import 'package:hotel_booking_app/core/network/app_client.dart';
import 'package:hotel_booking_app/features/wallet/data/wallet_models.dart';

class WalletRepository {
  final Dio _dio;

  WalletRepository({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  Future<WalletModel> getMyWallet() async {
    final res = await _dio.get('wallets/me');
    final data = res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
    return WalletModel.fromJson(data ?? <String, dynamic>{});
  }

  Future<List<WalletTransactionModel>> getMyTransactions({int page = 0, int size = 30}) async {
    final res = await _dio.get(
      'wallets/me/transactions',
      queryParameters: {'page': page, 'size': size},
    );
    final data = res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
    final content = data?['content'] as List<dynamic>? ?? [];
    return content
        .whereType<Map<String, dynamic>>()
        .map(WalletTransactionModel.fromJson)
        .toList();
  }

  Future<List<WithdrawalRequestModel>> getMyWithdrawals({int page = 0, int size = 30}) async {
    final res = await _dio.get(
      'wallets/me/withdrawals',
      queryParameters: {'page': page, 'size': size},
    );
    final data = res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
    final content = data?['content'] as List<dynamic>? ?? [];
    return content
        .whereType<Map<String, dynamic>>()
        .map(WithdrawalRequestModel.fromJson)
        .toList();
  }

  Future<WithdrawalRequestModel> createWithdrawal({
    required double amount,
    required String bankName,
    required String bankAccountNumber,
    required String bankAccountName,
  }) async {
    final res = await _dio.post(
      'wallets/me/withdrawals',
      data: {
        'amount': amount,
        'bankName': bankName.trim(),
        'bankAccountNumber': bankAccountNumber.trim(),
        'bankAccountName': bankAccountName.trim(),
      },
    );
    final data = res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
    return WithdrawalRequestModel.fromJson(data ?? <String, dynamic>{});
  }
}
