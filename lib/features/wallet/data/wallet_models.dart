import 'package:hotel_booking_app/core/models/json_parsers.dart';

class WalletModel {
  final int walletId;
  final double availableBalance;
  final double pendingBalance;
  final double lockedBalance;
  final String currency;
  final String status;

  WalletModel({
    required this.walletId,
    required this.availableBalance,
    required this.pendingBalance,
    required this.lockedBalance,
    required this.currency,
    required this.status,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      walletId: safeAsInt(json['walletId']),
      availableBalance: safeAsDouble(json['availableBalance']),
      pendingBalance: safeAsDouble(json['pendingBalance']),
      lockedBalance: safeAsDouble(json['lockedBalance']),
      currency: (json['currency'] ?? 'VND').toString(),
      status: (json['status'] ?? 'ACTIVE').toString(),
    );
  }
}

class WalletTransactionModel {
  final int transactionId;
  final String type;
  final String direction;
  final double amount;
  final double balanceAfter;
  final String description;
  final String createdAt;

  WalletTransactionModel({
    required this.transactionId,
    required this.type,
    required this.direction,
    required this.amount,
    required this.balanceAfter,
    required this.description,
    required this.createdAt,
  });

  bool get isCredit => direction.toUpperCase() == 'CREDIT';

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) {
    return WalletTransactionModel(
      transactionId: safeAsInt(json['transactionId']),
      type: (json['type'] ?? '').toString(),
      direction: (json['direction'] ?? 'CREDIT').toString(),
      amount: safeAsDouble(json['amount']),
      balanceAfter: safeAsDouble(json['balanceAfter']),
      description: (json['description'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}

class WithdrawalRequestModel {
  final int withdrawalId;
  final double amount;
  final String bankName;
  final String bankAccountNumber;
  final String bankAccountName;
  final String status;
  final String? adminNote;
  final String createdAt;

  WithdrawalRequestModel({
    required this.withdrawalId,
    required this.amount,
    required this.bankName,
    required this.bankAccountNumber,
    required this.bankAccountName,
    required this.status,
    this.adminNote,
    required this.createdAt,
  });

  factory WithdrawalRequestModel.fromJson(Map<String, dynamic> json) {
    return WithdrawalRequestModel(
      withdrawalId: safeAsInt(json['withdrawalId']),
      amount: safeAsDouble(json['amount']),
      bankName: (json['bankName'] ?? '').toString(),
      bankAccountNumber: (json['bankAccountNumber'] ?? '').toString(),
      bankAccountName: (json['bankAccountName'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      adminNote: json['adminNote']?.toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}
