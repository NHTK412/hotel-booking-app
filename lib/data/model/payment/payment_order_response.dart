class PaymentOrderResponse {
  final String paymentUrl;
  final String orderToken;
  final String returnMessage;
  final String provider;
  final int returnCode;

  PaymentOrderResponse({
    required this.paymentUrl,
    required this.orderToken,
    required this.returnMessage,
    required this.provider,
    required this.returnCode,
  });

  factory PaymentOrderResponse.fromJson(Map<String, dynamic> json) {
    final url = (json['payment_url'] ?? json['order_url'] ?? '').toString();
    return PaymentOrderResponse(
      paymentUrl: url,
      orderToken: (json['order_token'] ?? '').toString(),
      returnMessage: (json['return_message'] ?? '').toString(),
      provider: (json['provider'] ?? 'VNPAY').toString(),
      returnCode: json['return_code'] is int
          ? json['return_code'] as int
          : int.tryParse(json['return_code']?.toString() ?? '1') ?? 1,
    );
  }
}
