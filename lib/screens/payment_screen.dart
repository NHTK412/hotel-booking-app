import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/app_router.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/model/booking/booking_detail.dart';
import 'package:hotel_booking_app/data/model/booking/booking_request.dart';
import 'package:hotel_booking_app/data/model/payment/create_payment_order_request.dart';
import 'package:hotel_booking_app/data/model/payment/payment_order_response.dart';
import 'package:hotel_booking_app/data/repositories/booking_repostiory.dart';
import 'package:hotel_booking_app/data/repositories/payment_repository.dart';
import 'package:hotel_booking_app/data/service/booking_service.dart';
import 'package:hotel_booking_app/data/service/payment_service.dart';
import 'package:hotel_booking_app/features/payment/presentation/payment_result_screen.dart';
import 'package:hotel_booking_app/features/voucher/presentation/voucher_input_widget.dart';
import 'package:hotel_booking_app/features/wallet/data/wallet_repository.dart';
import 'package:hotel_booking_app/screens/web_view_screen.dart';
import 'package:intl/intl.dart';

class PaymentScreen extends StatefulWidget {
  final BookingParams bookingParams;

  const PaymentScreen({super.key, required this.bookingParams});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _isLoading = false;
  String _selectedProvider = 'VNPAY';
  double _walletBalance = 0;
  VoucherApplyResult? _appliedVoucher;

  @override
  void initState() {
    super.initState();
    _loadWalletBalance();
  }

  Future<void> _loadWalletBalance() async {
    try {
      final wallet = await WalletRepository().getMyWallet();
      if (mounted) {
        setState(() => _walletBalance = wallet.availableBalance);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final DateTime start = DateTime(
      widget.bookingParams.checkInDate!.year,
      widget.bookingParams.checkInDate!.month,
      widget.bookingParams.checkInDate!.day,
    );
    final DateTime end = DateTime(
      widget.bookingParams.checkOutDate!.year,
      widget.bookingParams.checkOutDate!.month,
      widget.bookingParams.checkOutDate!.day,
    );
    int nights = end.difference(start).inDays;
    if (nights <= 0) nights = 1;

    final double pricePerNight = widget.bookingParams.originalPrice;
    final double totalOriginal = pricePerNight * nights;
    final double discountPercent = widget.bookingParams.discountedPrice;
    final double totalDiscountAmount = totalOriginal * (discountPercent / 100);
    final double subtotalBeforeVoucher =
        (totalOriginal - totalDiscountAmount).clamp(0, double.infinity);
    final double voucherDiscount = _appliedVoucher?.discountAmount ?? 0;
    final double finalTotalPrice =
        (subtotalBeforeVoucher - voucherDiscount).clamp(0, double.infinity);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Xác nhận & thanh toán'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildOrderDetailCard(nights),
                const SizedBox(height: 16),
                _buildCustomerInfoCard(),
                const SizedBox(height: 16),
                VoucherInputWidget(
                  accommodationId: widget.bookingParams.accommodationId,
                  orderAmount: subtotalBeforeVoucher,
                  appliedVoucher: _appliedVoucher,
                  onApplied: (result) {
                    setState(() {
                      _appliedVoucher = result;
                    });
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Phương thức thanh toán',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _buildPaymentMethods(finalTotalPrice),
              ],
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.3),
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(
        totalOriginal: totalOriginal,
        totalDiscount: totalDiscountAmount,
        voucherCode: _appliedVoucher?.code,
        voucherDiscount: voucherDiscount,
        finalPrice: finalTotalPrice,
      ),
    );
  }

  Widget _buildOrderDetailCard(int nights) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
            ),
            child: Row(
              children: [
                const Icon(Icons.hotel_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.bookingParams.accommodationName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.bookingParams.roomTypeName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _buildMiniTag(Icons.nightlight_round, '$nights đêm'),
                    _buildMiniTag(
                      Icons.schedule_rounded,
                      'Nhận phòng: ${widget.bookingParams.checkInTime}',
                    ),
                  ],
                ),
                const Divider(height: 24, color: AppColors.border),
                _buildDateRow(
                  'Nhận phòng',
                  _formatFullDateTime(
                    widget.bookingParams.checkInDate!,
                    widget.bookingParams.checkInTime!,
                  ),
                ),
                const SizedBox(height: 8),
                _buildDateRow(
                  'Trả phòng',
                  _formatFullDateTime(
                    widget.bookingParams.checkOutDate!,
                    widget.bookingParams.checkOutTime!,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.successBorder),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: AppColors.successText,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Hủy phòng linh hoạt theo chính sách',
                        style: TextStyle(
                          color: AppColors.successText,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thông tin khách nhận phòng',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _buildInfoRow('Họ và tên', widget.bookingParams.customerName ?? ''),
          _buildInfoRow(
            'Số điện thoại',
            widget.bookingParams.customerPhone ?? '',
          ),
          _buildInfoRow(
            'Email',
            widget.bookingParams.customerEmail ?? '',
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethods(double finalPrice) {
    final bool canUseWallet = _walletBalance >= finalPrice && finalPrice > 0;
    final formatter = NumberFormat('#,###');

    return Column(
      children: [
        _buildPaymentOptionTile(
          selected: _selectedProvider == 'VNPAY',
          enabled: true,
          icon: Icons.qr_code_2_rounded,
          iconBg: AppColors.primarySoft,
          iconColor: AppColors.primary,
          activeBorder: AppColors.primary,
          title: 'VNPay',
          subtitle: 'Thẻ ATM nội địa, QR Ngân hàng & Ví VNPay',
          onTap: () => setState(() => _selectedProvider = 'VNPAY'),
        ),
        const SizedBox(height: 10),
        _buildPaymentOptionTile(
          selected: _selectedProvider == 'WALLET',
          enabled: canUseWallet,
          icon: Icons.account_balance_wallet_rounded,
          iconBg: AppColors.successSoft,
          iconColor: AppColors.successText,
          activeBorder: AppColors.successText,
          title: 'Ví nội bộ',
          subtitle:
              'Số dư khả dụng: ${formatter.format(_walletBalance.round())} đ'
              '${canUseWallet ? '' : ' (Chưa đủ số dư)'}',
          onTap: canUseWallet
              ? () => setState(() => _selectedProvider = 'WALLET')
              : null,
        ),
      ],
    );
  }

  Widget _buildPaymentOptionTile({
    required bool selected,
    required bool enabled,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required Color activeBorder,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.55,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? activeBorder : AppColors.border,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 24, color: iconColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? activeBorder : AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar({
    required double totalOriginal,
    required double totalDiscount,
    String? voucherCode,
    double voucherDiscount = 0,
    required double finalPrice,
  }) {
    final formatter = NumberFormat('#,###');
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildPriceDetailRow('Tổng giá phòng', totalOriginal),
              if (totalDiscount > 0) ...[
                const SizedBox(height: 6),
                _buildPriceDetailRow(
                  'Giảm giá ưu đãi',
                  totalDiscount,
                  isDiscount: true,
                ),
              ],
              if (voucherDiscount > 0 && voucherCode != null) ...[
                const SizedBox(height: 6),
                _buildPriceDetailRow(
                  'Mã giảm giá ($voucherCode)',
                  voucherDiscount,
                  isDiscount: true,
                ),
              ],
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: AppColors.border),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Tổng thanh toán',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${formatter.format(finalPrice)} đ',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : () => _handlePayment(finalPrice),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.2,
                          ),
                        )
                      : Text(
                          _selectedProvider == 'WALLET'
                              ? 'Thanh toán bằng Ví nội bộ'
                              : 'Thanh toán qua VNPay',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handlePayment(double finalPrice) async {
    setState(() => _isLoading = true);

    try {
      final BookingRequest bookingRequest = BookingRequest(
        roomTypeId: widget.bookingParams.roomTypeId,
        customerName: widget.bookingParams.customerName!,
        customerPhone: widget.bookingParams.customerPhone!,
        customerEmail: widget.bookingParams.customerEmail!,
        checkInDate: widget.bookingParams.checkInDate!,
        checkOutDate: widget.bookingParams.checkOutDate!,
        voucherCode: _appliedVoucher?.code,
      );

      final ApiResponse<BookingDetail> result = await BookingRepository(
        bookingService: BookingService(),
      ).createBooking(bookingRequest);

      final bool isBookingCreated =
          (result.code == 200 || result.code == 201) && result.data != null;
      if (isBookingCreated) {
        final int bookingId = result.data!.bookingId;

        final CreatePaymentOrderRequest paymentRequest =
            CreatePaymentOrderRequest(
              bookingId: bookingId,
              description: 'Thanh toan don dat phong #$bookingId',
              provider: _selectedProvider,
            );

        final ApiResponse<PaymentOrderResponse> paymentResult =
            await PaymentRepository(
              paymentService: PaymentService(),
            ).createPaymentOrder(paymentRequest);

        final bool isPaymentCreated =
            (paymentResult.code == 200 || paymentResult.code == 201) &&
            paymentResult.data != null;
        if (isPaymentCreated) {
          if (_selectedProvider == 'WALLET') {
            if (mounted) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (context) =>
                      PaymentResultScreen(bookingId: bookingId),
                ),
              );
            }
          } else if (paymentResult.data!.paymentUrl.isNotEmpty) {
            final paymentUrl = paymentResult.data!.paymentUrl;
            if (mounted) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) =>
                      WebViewScreen(url: paymentUrl, bookingId: bookingId),
                ),
              );
            }
          } else {
            _showErrorDialog('Không nhận được đường dẫn thanh toán từ VNPay.');
          }
        } else {
          _showErrorDialog(
            'Lỗi tạo giao dịch thanh toán: ${paymentResult.message}',
          );
        }
      } else {
        _showErrorDialog(
          result.message ?? 'Loại phòng không còn sẵn có cho ngày đã chọn.',
        );
      }
    } catch (e) {
      _showErrorDialog('Đã xảy ra lỗi: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorDialog(String message) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thông báo'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  String _formatFullDateTime(DateTime date, String hour) {
    const weekDays = [
      '',
      'Thứ 2',
      'Thứ 3',
      'Thứ 4',
      'Thứ 5',
      'Thứ 6',
      'Thứ 7',
      'Chủ Nhật',
    ];
    return '${weekDays[date.weekday]}, ${DateFormat('dd/MM/yyyy').format(date)} ($hour)';
  }

  Widget _buildPriceDetailRow(
    String label,
    double amount, {
    bool isDiscount = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
        ),
        Text(
          '${isDiscount ? '-' : ''}${NumberFormat('#,###').format(amount.abs())} đ',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: isDiscount ? AppColors.danger : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniTag(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateRow(String label, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
        ),
        Text(
          val,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String val, {bool isLast = false}) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.5,
              ),
            ),
            Flexible(
              child: Text(
                val,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        if (!isLast) const Divider(height: 18, color: AppColors.border),
      ],
    );
  }
}
