import 'package:hotel_booking_app/core/models/json_parsers.dart';

class UserVoucherWalletItem {
  final int userVoucherId;
  final int voucherId;
  final String code;
  final String scope; // PLATFORM | ACCOMMODATION
  final int? accommodationId;
  final String? accommodationName;
  final String discountType; // PERCENTAGE | FIXED_AMOUNT
  final double discountValue;
  final double? maxDiscountAmount;
  final double minOrderValue;
  final int totalQuota;
  final int usedCount;
  final int remainingQuota;
  final int maxUsagePerUser;
  final int userUsedCount;
  final DateTime? startAt;
  final DateTime? endAt;
  final String status;
  final String source; // CLAIMED | GIFTED
  final DateTime? savedAt;
  final String walletStatus; // AVAILABLE | USED | EXPIRED | INACTIVE
  final bool eligibleForOrder;
  final String? ineligibleReason;
  final double? estimatedDiscount;

  const UserVoucherWalletItem({
    required this.userVoucherId,
    required this.voucherId,
    required this.code,
    required this.scope,
    this.accommodationId,
    this.accommodationName,
    required this.discountType,
    required this.discountValue,
    this.maxDiscountAmount,
    required this.minOrderValue,
    required this.totalQuota,
    required this.usedCount,
    required this.remainingQuota,
    required this.maxUsagePerUser,
    required this.userUsedCount,
    this.startAt,
    this.endAt,
    required this.status,
    required this.source,
    this.savedAt,
    required this.walletStatus,
    required this.eligibleForOrder,
    this.ineligibleReason,
    this.estimatedDiscount,
  });

  bool get isPlatform => scope == 'PLATFORM';
  bool get isGifted => source == 'GIFTED';
  bool get isAvailable => walletStatus == 'AVAILABLE';

  factory UserVoucherWalletItem.fromJson(Map<String, dynamic> json) {
    return UserVoucherWalletItem(
      userVoucherId: safeAsInt(json['userVoucherId']),
      voucherId: safeAsInt(json['voucherId']),
      code: safeAsString(json['code']),
      scope: safeAsString(json['scope'], fallback: 'PLATFORM'),
      accommodationId: json['accommodationId'] != null
          ? safeAsInt(json['accommodationId'])
          : null,
      accommodationName: json['accommodationName']?.toString(),
      discountType: safeAsString(json['discountType'], fallback: 'FIXED_AMOUNT'),
      discountValue: safeAsDouble(json['discountValue']),
      maxDiscountAmount: json['maxDiscountAmount'] != null
          ? safeAsDouble(json['maxDiscountAmount'])
          : null,
      minOrderValue: safeAsDouble(json['minOrderValue']),
      totalQuota: safeAsInt(json['totalQuota']),
      usedCount: safeAsInt(json['usedCount']),
      remainingQuota: safeAsInt(json['remainingQuota']),
      maxUsagePerUser: safeAsInt(json['maxUsagePerUser'], fallback: 1),
      userUsedCount: safeAsInt(json['userUsedCount']),
      startAt: json['startAt'] != null
          ? DateTime.tryParse(json['startAt'].toString())
          : null,
      endAt: json['endAt'] != null
          ? DateTime.tryParse(json['endAt'].toString())
          : null,
      status: safeAsString(json['status'], fallback: 'ACTIVE'),
      source: safeAsString(json['source'], fallback: 'CLAIMED'),
      savedAt: json['savedAt'] != null
          ? DateTime.tryParse(json['savedAt'].toString())
          : null,
      walletStatus: safeAsString(json['walletStatus'], fallback: 'AVAILABLE'),
      eligibleForOrder: safeAsBool(json['eligibleForOrder']),
      ineligibleReason: json['ineligibleReason']?.toString(),
      estimatedDiscount: json['estimatedDiscount'] != null
          ? safeAsDouble(json['estimatedDiscount'])
          : null,
    );
  }
}
