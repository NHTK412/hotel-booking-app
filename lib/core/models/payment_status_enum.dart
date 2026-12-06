enum PaymentStatusEnum {
  pending,
  success,
  failed,
  refundPending,
  refunded,
  unknown;

  static PaymentStatusEnum fromJson(dynamic raw) {
    if (raw == null) return PaymentStatusEnum.unknown;
    switch (raw.toString().trim().toUpperCase()) {
      case 'PENDING':
        return PaymentStatusEnum.pending;
      case 'SUCCESS':
        return PaymentStatusEnum.success;
      case 'FAILED':
        return PaymentStatusEnum.failed;
      case 'REFUND_PENDING':
        return PaymentStatusEnum.refundPending;
      case 'REFUNDED':
        return PaymentStatusEnum.refunded;
      default:
        return PaymentStatusEnum.unknown;
    }
  }
}
