import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/di/service_locator.dart';
import 'package:hotel_booking_app/core/models/booking_status_enum.dart';
import 'package:hotel_booking_app/core/models/json_parsers.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/features/payment/data/payment_status_repository.dart';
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
      final data =
          res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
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
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Không thể xác minh trạng thái thanh toán. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isSuccess =
        _paid || _bookingStatus == BookingStatusEnum.confirmed;
    final bool isFailed = _bookingStatus == BookingStatusEnum.expired ||
        _bookingStatus == BookingStatusEnum.canceled;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text('Kết quả thanh toán #${widget.bookingId}')),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: SingleChildScrollView(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isLoading) ...[
                      const CircularProgressIndicator(color: AppColors.primary),
                      const SizedBox(height: 16),
                      const Text(
                        'Đang xác minh giao dịch với máy chủ...',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14.5,
                        ),
                      ),
                    ] else if (_errorMessage != null) ...[
                      _buildStatusBadge(
                        icon: Icons.error_outline_rounded,
                        color: AppColors.danger,
                        bgColor: AppColors.dangerSoft,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed: () {
                          _attempts = 0;
                          setState(() => _isLoading = true);
                          _pollStatus();
                        },
                        child: const Text('Kiểm tra lại'),
                      ),
                    ] else if (isSuccess) ...[
                      _buildStatusBadge(
                        icon: Icons.check_circle_rounded,
                        color: AppColors.successText,
                        bgColor: AppColors.successSoft,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Thanh toán thành công!',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Đơn đặt phòng #${widget.bookingId} đã được xác nhận.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      if (_qrToken != null && _qrToken!.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSoft,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'Mã QR nhận phòng ngoại tuyến',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Xuất trình tại quầy lễ tân (hiệu lực 24 giờ)',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 12),
                              QrImageView(
                                data: _qrToken!,
                                version: QrVersions.auto,
                                size: 190,
                                backgroundColor: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ] else if (isFailed) ...[
                      _buildStatusBadge(
                        icon: Icons.cancel_rounded,
                        color: AppColors.danger,
                        bgColor: AppColors.dangerSoft,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Thanh toán chưa hoàn tất hoặc đơn đã hết hạn',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ] else ...[
                      _buildStatusBadge(
                        icon: Icons.hourglass_top_rounded,
                        color: AppColors.warningText,
                        bgColor: AppColors.warningSoft,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Giao dịch đang được xử lý...',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Hệ thống sẽ tự động cập nhật khi nhận được xác nhận từ VNPay.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () => context.go('/calendar'),
                        child: const Text('Xem lịch sử đặt phòng'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge({
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      width: 78,
      height: 78,
      decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
      child: Icon(icon, size: 46, color: color),
    );
  }
}
