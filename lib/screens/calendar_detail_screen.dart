import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/data/enum/booking_status_enum.dart';
import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/model/booking/booking_detail.dart';
import 'package:hotel_booking_app/data/model/booking/booking_summary.dart';
import 'package:hotel_booking_app/data/model/payment/create_payment_order_request.dart';
import 'package:hotel_booking_app/data/model/payment/payment_order_response.dart';
import 'package:hotel_booking_app/data/repositories/booking_repostiory.dart';
import 'package:hotel_booking_app/data/repositories/payment_repository.dart';
import 'package:hotel_booking_app/data/repositories/review_repository.dart';
import 'package:hotel_booking_app/data/service/booking_service.dart';
import 'package:hotel_booking_app/data/service/payment_service.dart';
import 'package:hotel_booking_app/data/service/review_service.dart';
import 'package:hotel_booking_app/screens/web_view_screen.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class CalendarDetailScreen extends StatefulWidget {
  final int initialTabIndex;

  const CalendarDetailScreen({super.key, this.initialTabIndex = 0});

  static int tabIndexForStatus(BookingStatusEnum status) {
    switch (status) {
      case BookingStatusEnum.waitingForPayment:
        return 0;
      case BookingStatusEnum.confirmed:
        return 1;
      case BookingStatusEnum.checkIn:
        return 2;
      case BookingStatusEnum.checkedOut:
        return 3;
      case BookingStatusEnum.canceled:
      case BookingStatusEnum.expired:
      case BookingStatusEnum.noShow:
        return 4;
    }
  }

  @override
  State<CalendarDetailScreen> createState() => _CalendarDetailScreenState();
}

class _CalendarDetailScreenState extends State<CalendarDetailScreen> {
  final BookingRepository _bookingRepository = BookingRepository(
    bookingService: BookingService(),
  );
  final ReviewRepository _reviewRepository = ReviewRepository(
    reviewService: ReviewService(),
  );

  bool _isLoading = false;

  int _calculateNights(DateTime? checkIn, DateTime? checkOut) {
    if (checkIn == null || checkOut == null) return 1;
    final start = DateTime(checkIn.year, checkIn.month, checkIn.day);
    final end = DateTime(checkOut.year, checkOut.month, checkOut.day);
    final diff = end.difference(start).inDays;
    return diff > 0 ? diff : 1;
  }

  String _formatVnd(double amount) {
    return '${NumberFormat('#,###').format(amount.round())} đ';
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      initialIndex: widget.initialTabIndex.clamp(0, 4),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary,
              size: 18,
            ),
            onPressed: () => context.pop(),
          ),
          centerTitle: true,
          title: const Text('Lịch trình chi tiết'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(50),
            child: Container(
              alignment: Alignment.centerLeft,
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                padding: EdgeInsets.symmetric(horizontal: 12),
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.primary,
                indicatorWeight: 2.8,
                indicatorSize: TabBarIndicatorSize.label,
                dividerColor: Colors.transparent,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
                unselectedLabelStyle: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
                tabs: [
                  Tab(text: 'Chờ thanh toán'),
                  Tab(text: 'Chờ nhận'),
                  Tab(text: 'Đang lưu trú'),
                  Tab(text: 'Đã trả'),
                  Tab(text: 'Đã hủy'),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            _buildListByStatus(BookingStatusEnum.waitingForPayment),
            _buildListByStatus(BookingStatusEnum.confirmed),
            _buildListByStatus(BookingStatusEnum.checkIn),
            _buildListByStatus(BookingStatusEnum.checkedOut),
            _buildListByStatus(BookingStatusEnum.canceled),
          ],
        ),
      ),
    );
  }

  Widget _buildListByStatus(BookingStatusEnum status) {
    return FutureBuilder<ApiResponse<List<BookingSummary>>>(
      future: _bookingRepository.getBookingByMe(status: status),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Không thể tải danh sách đơn đặt phòng.',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
          );
        }

        final list = snapshot.data?.data ?? [];
        if (list.isEmpty) {
          return _buildEmptyState();
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => setState(() {}),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) => _buildBookingCard(list[index]),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(
            Icons.receipt_long_outlined,
            size: 56,
            color: AppColors.textMuted,
          ),
          SizedBox(height: 12),
          Text(
            'Chưa có đơn đặt phòng ở mục này',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingCard(BookingSummary booking) {
    final int nights = _calculateNights(booking.checkInAt, booking.checkOutAt);
    final String checkInText = booking.checkInAt != null
        ? DateFormat('dd/MM/yyyy').format(booking.checkInAt!)
        : '--/--';
    final String checkOutText = booking.checkOutAt != null
        ? DateFormat('dd/MM/yyyy').format(booking.checkOutAt!)
        : '--/--';

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showBookingDetailModal(booking.bookingId),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hàng 1: Mã đơn + Badge trạng thái
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.confirmation_number_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Đơn đặt phòng #${booking.bookingId}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            booking.customerName,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  _buildStatusBadge(booking.status),
                ],
              ),

              const SizedBox(height: 14),

              // Hàng 2: Thanh thời gian nhận/trả phòng kiểu Boarding Pass
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Nhận phòng',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            checkInText,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '$nights đêm',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'Trả phòng',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            checkOutText,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Hàng 3: Tổng tiền + Xem chi tiết
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatVnd(booking.finalPrice),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        booking.status == BookingStatusEnum.waitingForPayment
                            ? 'Thanh toán / Chi tiết'
                            : 'Xem chi tiết',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openGoogleMapsDirection(
    double latitude,
    double longitude,
  ) async {
    final Uri uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude&travelmode=driving',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _handlePayment(BookingDetail bookingDetail) async {
    _showBlockingLoader();

    String? redirectUrl;
    String? errorMessage;

    try {
      final CreatePaymentOrderRequest paymentRequest =
          CreatePaymentOrderRequest(
            bookingId: bookingDetail.bookingId,
            description: 'Thanh toan don dat phong #${bookingDetail.bookingId}',
            provider: 'VNPAY',
          );

      final ApiResponse<PaymentOrderResponse> paymentResult =
          await PaymentRepository(
            paymentService: PaymentService(),
          ).createPaymentOrder(paymentRequest);

      if ((paymentResult.code == 200 || paymentResult.code == 201) &&
          paymentResult.data != null &&
          paymentResult.data!.paymentUrl.isNotEmpty) {
        redirectUrl = paymentResult.data!.paymentUrl;
      } else {
        errorMessage =
            'Lỗi tạo cổng thanh toán VNPay: ${paymentResult.message}';
      }
    } catch (e) {
      errorMessage = 'Đã xảy ra lỗi: $e';
    } finally {
      _hideBlockingLoader();
    }

    if (!mounted) return;

    if (redirectUrl != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => WebViewScreen(
            url: redirectUrl!,
            bookingId: bookingDetail.bookingId,
          ),
        ),
      );
    } else if (errorMessage != null) {
      _showErrorDialog(errorMessage);
    }
  }

  void _showErrorDialog(String message) {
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

  void _showBlockingLoader() {
    if (!mounted || _isLoading) return;
    _isLoading = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (_) => const Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
    ).then((_) {
      if (mounted) _isLoading = false;
    });
  }

  void _hideBlockingLoader() {
    if (!_isLoading || !mounted) return;
    _isLoading = false;
    Navigator.of(context, rootNavigator: true).pop();
  }

  void _showBookingDetailModal(int bookingId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: FutureBuilder<ApiResponse<BookingDetail>>(
              future: _bookingRepository.getBookingDetailById(bookingId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 300,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  );
                }
                if (snapshot.hasError || snapshot.data?.data == null) {
                  return const SizedBox(
                    height: 220,
                    child: Center(
                      child: Text(
                        'Không thể tải chi tiết đơn đặt phòng.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                final booking = snapshot.data!.data!;
                final int nights = _calculateNights(
                  booking.checkInAt,
                  booking.checkOutAt,
                );
                final double discount =
                    booking.originalPrice - booking.finalPrice;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Header: Mã đơn + Badge trạng thái tương phản cao
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Đơn #${booking.bookingId}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        _buildStatusBadge(booking.status),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Khối 1 (Ưu tiên cao nhất): Khách sạn + Phòng + Nút Chỉ đường
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primaryBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.hotel_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      booking.accommodationName,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${booking.roomType} · Phòng ${booking.roomNumber}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _openGoogleMapsDirection(
                                booking.lat,
                                booking.lng,
                              ),
                              icon: const Icon(
                                Icons.directions_rounded,
                                size: 17,
                              ),
                              label: const Text('Chỉ đường trên bản đồ'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                backgroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Khối 2: Timeline Nhận phòng — Số đêm — Trả phòng
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Nhận phòng',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  DateFormat(
                                    'dd/MM/yyyy',
                                  ).format(booking.checkInAt),
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const Text(
                                  'Từ 14:00',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              '$nights đêm',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'Trả phòng',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  DateFormat(
                                    'dd/MM/yyyy',
                                  ).format(booking.checkOutAt),
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const Text(
                                  'Trước 12:00',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Khối 3: Thông tin khách nhận phòng (gọn)
                    Container(
                      padding: const EdgeInsets.all(14),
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
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildCompactInfoRow(
                            Icons.person_outline_rounded,
                            booking.customerName,
                          ),
                          const SizedBox(height: 6),
                          _buildCompactInfoRow(
                            Icons.phone_android_rounded,
                            booking.customerPhone,
                          ),
                          const SizedBox(height: 6),
                          _buildCompactInfoRow(
                            Icons.mail_outline_rounded,
                            booking.customerEmail,
                          ),
                        ],
                      ),
                    ),

                    // Mã QR nhận phòng khi đơn đang chờ nhận
                    if (booking.status == BookingStatusEnum.confirmed) ...[
                      const SizedBox(height: 18),
                      _buildQRCodeSection(booking),
                    ],

                    const SizedBox(height: 14),

                    // Khối 4: Chi tiết thanh toán
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          _buildPriceItem(
                            'Giá gốc',
                            booking.originalPrice,
                            isTotal: false,
                          ),
                          if (discount > 0) ...[
                            const SizedBox(height: 6),
                            _buildPriceItem(
                              'Giảm giá ưu đãi',
                              -discount,
                              isTotal: false,
                              color: AppColors.danger,
                            ),
                          ],
                          const Divider(height: 20, color: AppColors.border),
                          _buildPriceItem(
                            'Tổng thanh toán',
                            booking.finalPrice,
                            isTotal: true,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Khối 5: Nút hành động phân cấp rõ ràng
                    if (booking.status == BookingStatusEnum.waitingForPayment)
                      Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: SizedBox(
                              height: 50,
                              child: OutlinedButton.icon(
                                onPressed: () => _handleCancelBooking(
                                  booking.bookingId,
                                  sheetContext,
                                ),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Hủy phòng',
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  foregroundColor: AppColors.danger,
                                  side: const BorderSide(
                                    color: AppColors.dangerBorder,
                                  ),
                                  backgroundColor: AppColors.dangerSoft,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 6,
                            child: SizedBox(
                              height: 50,
                              child: ElevatedButton.icon(
                                onPressed: () => _handlePayment(booking),
                                icon: const Icon(
                                  Icons.payment_rounded,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Thanh toán ngay',
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                    if (booking.status == BookingStatusEnum.checkedOut &&
                        booking.reviewId == 0)
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              _showReviewDialog(booking.bookingId),
                          icon: const Icon(Icons.rate_review_outlined, size: 18),
                          label: const Text('Viết đánh giá'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.successText,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleCancelBooking(
    int bookingId,
    BuildContext bottomSheetContext,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    _showBlockingLoader();

    bool cancelSuccess = false;
    String? errorMessage;

    try {
      await _bookingRepository.cancelBookingById(bookingId);
      cancelSuccess = true;
    } catch (e) {
      errorMessage = 'Lỗi khi hủy phòng: $e';
    } finally {
      _hideBlockingLoader();
    }

    if (!mounted) return;

    if (cancelSuccess) {
      if (bottomSheetContext.mounted) {
        bottomSheetContext.pop();
      }
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Hủy đặt phòng thành công'),
          duration: Duration(seconds: 2),
        ),
      );
      setState(() {});
    } else if (errorMessage != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildCompactInfoRow(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textBody,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildQRCodeSection(BookingDetail booking) {
    return Center(
      child: Column(
        children: [
          const Text(
            'MÃ QR NHẬN PHÒNG',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                'https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=booking_${booking.bookingId}',
                width: 190,
                height: 190,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 190,
                  height: 190,
                  color: AppColors.surfaceMuted,
                  child: const Icon(
                    Icons.qr_code_2_rounded,
                    size: 90,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Xuất trình mã này cho lễ tân khi nhận phòng',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(BookingStatusEnum status) {
    final style = _getStatusStyle(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: style.border),
      ),
      child: Text(
        style.label,
        style: TextStyle(
          color: style.fg,
          fontWeight: FontWeight.w700,
          fontSize: 11.5,
        ),
      ),
    );
  }

  Widget _buildPriceItem(
    String label,
    double price, {
    required bool isTotal,
    Color? color,
  }) {
    final String sign = price < 0 ? '-' : '';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 15 : 13.5,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
            color: isTotal ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        Text(
          '$sign${_formatVnd(price.abs())}',
          style: TextStyle(
            fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
            color: color ?? AppColors.textPrimary,
            fontSize: isTotal ? 17 : 13.5,
          ),
        ),
      ],
    );
  }

  ({String label, Color fg, Color bg, Color border}) _getStatusStyle(
    BookingStatusEnum status,
  ) {
    switch (status) {
      case BookingStatusEnum.waitingForPayment:
        return (
          label: 'Chờ thanh toán',
          fg: AppColors.waitingPayment,
          bg: AppColors.waitingPaymentSoft,
          border: AppColors.waitingPaymentBorder,
        );
      case BookingStatusEnum.confirmed:
        return (
          label: 'Chờ nhận phòng',
          fg: AppColors.warningText,
          bg: AppColors.warningSoft,
          border: AppColors.warningBorder,
        );
      case BookingStatusEnum.checkIn:
        return (
          label: 'Đang lưu trú',
          fg: AppColors.info,
          bg: AppColors.infoSoft,
          border: AppColors.infoBorder,
        );
      case BookingStatusEnum.checkedOut:
        return (
          label: 'Đã trả phòng',
          fg: AppColors.successText,
          bg: AppColors.successSoft,
          border: AppColors.successBorder,
        );
      case BookingStatusEnum.canceled:
        return (
          label: 'Đã hủy',
          fg: AppColors.danger,
          bg: AppColors.dangerSoft,
          border: AppColors.dangerBorder,
        );
      case BookingStatusEnum.expired:
        return (
          label: 'Hết hạn',
          fg: AppColors.textSecondary,
          bg: AppColors.surfaceMuted,
          border: AppColors.border,
        );
      case BookingStatusEnum.noShow:
        return (
          label: 'Không đến nhận',
          fg: AppColors.danger,
          bg: AppColors.dangerSoft,
          border: AppColors.dangerBorder,
        );
    }
  }

  void _showReviewDialog(int bookingId) {
    int selectedRating = 5;
    final TextEditingController commentController = TextEditingController();
    final rootNavigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (dialogStatefulContext, setModalState) {
            return AlertDialog(
              title: const Text(
                'Chia sẻ đánh giá',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return GestureDetector(
                          onTap: () {
                            setModalState(() => selectedRating = index + 1);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              Icons.star_rounded,
                              size: 32,
                              color: index < selectedRating
                                  ? AppColors.accent
                                  : AppColors.border,
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: commentController,
                      decoration: const InputDecoration(
                        hintText: 'Viết nhận xét của bạn...',
                      ),
                      maxLines: 4,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    commentController.dispose();
                  },
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (commentController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text('Vui lòng nhập nội dung đánh giá'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                      return;
                    }

                    final comment = commentController.text.trim();
                    final rating = selectedRating;
                    Navigator.pop(dialogContext);

                    showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => const PopScope(
                        canPop: false,
                        child: Dialog(
                          backgroundColor: Colors.transparent,
                          elevation: 0,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    );

                    try {
                      await _reviewRepository.submitReview(
                        bookingId: bookingId,
                        rating: rating,
                        comment: comment,
                      );
                      if (!mounted) return;
                      rootNavigator.pop();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Gửi đánh giá thành công'),
                          backgroundColor: AppColors.successText,
                        ),
                      );
                      rootNavigator.pop();
                      setState(() {});
                    } catch (e) {
                      if (!mounted) return;
                      if (rootNavigator.canPop()) rootNavigator.pop();
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Lỗi: $e'),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                    } finally {
                      commentController.dispose();
                    }
                  },
                  child: const Text('Gửi đánh giá'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
