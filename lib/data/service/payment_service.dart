import 'package:dio/dio.dart';
import 'package:hotel_booking_app/core/network/app_client.dart';
import 'package:hotel_booking_app/data/model/payment/create_payment_order_request.dart';

class PaymentService {
  final Dio dio = ApiClient().dio;

  Future<Response> createPaymentOrder(CreatePaymentOrderRequest request) async {
    return dio.post(
      'payments/create-order',
      data: request.toJson(),
    );
  }
}
