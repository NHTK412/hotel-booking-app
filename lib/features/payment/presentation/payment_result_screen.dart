import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/di/service_locator.dart';
import 'package:hotel_booking_app/core/models/booking_status_enum.dart';
import 'package:hotel_booking_app/core/models/json_parsers.dart';
import 'package:hotel_booking_app/features/payment/data/payment_status_repository.dart';
import 'package:dio/dio.dart';
import 'package:qr_flutter/qr_flutter.dart';

class PaymentResultScreen extends StatefulWidget {
  final int bookingId;

  const PaymentResultScreen({super.key, required this.bookingId});

  @override
  State<PaymentResultScreen> createState() => _PaymentResultScreenState();
}

class _PaymentResultScreenState extends State<PaymentResultScreen> {
  static const int _maxPollAttempts = 10;

  late final PaymentStatusRepository _repo;
  Timer? _pollTimer;
  int _attempts = 0;
  bool _isLoading = true;
  bool _paid = false;
  BookingStatusEnum _bookingStatus = BookingStatusEnum.waitingForPayment;
  String? _qrToken;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repo = PaymentStatusRepository(getIt<Dio>());
    _pollStatus();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollStatus() async {
    _attempts++;
    try {
      final res = await _repo.getBookingPaymentStatus(widget.bookingId);
      final data = res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
      if (!mounted) return;

      if (data != null) {
        final paid = safeAsBool(data['paid']);
        final status = BookingStatusEnum.fromJson(data['bookingStatus']);
        final qr = data['checkInQrToken']?.toString();

        setState(() {
          _paid = paid;
          _bookingStatus = status;
          _qrToken = qr;
          _isLoading = false;
          _errorMessage = null;
        });

        final bool isTerminal = paid ||
            status == BookingStatusEnum.canceled ||
            status == BookingStatusEnum.expired;
        if (!isTerminal && _attempts < _maxPollAttempts) {
          _pollTimer?.cancel();
          _pollTimer = Timer(const Duration(seconds: 2), _pollStatus);
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Không thể xác minh trạng thái thanh toán. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isSuccess = _paid || _bookingStatus == BookingStatusEnum.confirmed;
    final bool isFailed = _bookingStatus == BookingStatusEnum.expired ||
        _bookingStatus == BookingStatusEnum.canceled;

    return Scaffold(
      appBar: AppBar(title: Text('Kết quả thanh toán #${widget.bookingId}')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isLoading) ...[
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  const Text('Đang xác minh giao dịch với máy chủ...'),
                ] else if (_errorMessage != null) ...[
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(_errorMessage!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      _attempts = 0;
                      setState(() => _isLoading = true);
                      _pollStatus();
                    },
                    child: const Text('Kiểm tra lại'),
                  ),
                ] else if (isSuccess) ...[
                  const Icon(Icons.check_circle, size: 72, color: Colors.green),
                  const SizedBox(height: 12),
                  const Text(
                    'Thanh toán thành công!',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('Đơn đặt phòng #${widget.bookingId} đã được xác nhận.'),
                  if (_qrToken != null && _qrToken!.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Mã QR Check-in Offline (HMAC-SHA256 · Hiệu lực 24h)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    QrImageView(
                      data: _qrToken!,
                      version: QrVersions.auto,
                      size: 200,
                      backgroundColor: Colors.white,
                    ),
                  ],
                ] else if (isFailed) ...[
                  const Icon(Icons.cancel, size: 72, color: Colors.red),
                  const SizedBox(height: 12),
                  const Text(
                    'Thanh toán chưa hoàn tất hoặc đơn đã hết hạn',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ] else ...[
                  const Icon(Icons.hourglass_top, size: 64, color: Colors.orange),
                  const SizedBox(height: 12),
                  const Text(
                    'Giao dịch đang được xử lý...',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text('Hệ thống sẽ tự động cập nhật khi nhận được xác nhận từ ZaloPay.'),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.go('/calendar'),
                  child: const Text('Xem lịch sử đặt phòng'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
