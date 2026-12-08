import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/model/payment/create_payment_order_request.dart';
import 'package:hotel_booking_app/data/model/payment/payment_order_response.dart';
import 'package:hotel_booking_app/data/service/payment_service.dart';

class PaymentRepository {
  final PaymentService paymentService;

  PaymentRepository({required this.paymentService});

  Future<ApiResponse<PaymentOrderResponse>> createPaymentOrder(
    CreatePaymentOrderRequest request,
  ) async {
    final response = await paymentService.createPaymentOrder(request);
    return ApiResponse.fromJson(
      response.statusCode,
      response.data,
      (data) => PaymentOrderResponse.fromJson(data as Map<String, dynamic>),
    );
  }
}
