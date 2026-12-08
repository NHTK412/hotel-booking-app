class CreatePaymentOrderRequest {
  final int bookingId;
  final String description;
  final String provider;
  final String? idempotencyKey;

  CreatePaymentOrderRequest({
    required this.bookingId,
    required this.description,
    this.provider = 'VNPAY',
    this.idempotencyKey,
  });

  Map<String, dynamic> toJson() {
    return {
      'bookingId': bookingId,
      'description': description,
      'provider': provider,
      if (idempotencyKey != null && idempotencyKey!.isNotEmpty)
        'idempotencyKey': idempotencyKey,
    };
  }
}
