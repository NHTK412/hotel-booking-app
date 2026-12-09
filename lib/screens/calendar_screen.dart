import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/data/enum/booking_status_enum.dart';
import 'package:hotel_booking_app/data/model/booking/booking_summary.dart';
import 'package:hotel_booking_app/data/repositories/booking_repostiory.dart';
import 'package:hotel_booking_app/data/service/booking_service.dart';
import 'package:hotel_booking_app/screens/calendar_detail_screen.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final BookingRepository _bookingRepository = BookingRepository(
    bookingService: BookingService(),
  );

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  List<BookingSummary> _monthEvents = [];
  List<BookingSummary> _selectedDayBookings = [];
  bool _isLoadingList = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _fetchMonthBookings(_focusedDay);
    _fetchDayBookings(_focusedDay);
  }

  Future<void> _fetchMonthBookings(DateTime date) async {
    try {
      final response = await _bookingRepository.getBookingByMe(
        year: date.year,
        month: date.month,
        size: 100,
        status: BookingStatusEnum.confirmed,
      );
      if (mounted) {
        setState(() => _monthEvents = response.data ?? []);
      }
    } catch (_) {}
  }

  Future<void> _fetchDayBookings(DateTime date) async {
    setState(() {
      _isLoadingList = true;
      _selectedDayBookings = [];
    });

    try {
      final response = await _bookingRepository.getBookingByMe(
        day: date.day,
        month: date.month,
        year: date.year,
        size: 50,
        status: BookingStatusEnum.confirmed,
      );
      if (mounted) {
        setState(() => _selectedDayBookings = response.data ?? []);
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isLoadingList = false);
      }
    }
  }

  List<BookingSummary> _getEventsForDay(DateTime day) {
    return _monthEvents
        .where((booking) => isSameDay(booking.checkInAt, day))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Lịch trình đặt phòng'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/calendar_detail'),
            icon: const Icon(Icons.list_alt_rounded, size: 18),
            label: const Text('Tất cả'),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          _buildCalendarCard(),
          const SizedBox(height: 16),
          _buildListHeader(),
          Expanded(
            child: _isLoadingList
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _buildBookingList(_selectedDayBookings),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TableCalendar(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        startingDayOfWeek: StartingDayOfWeek.monday,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextFormatter: (date, _) => 'Tháng ${date.month}, ${date.year}',
          titleTextStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16.5,
            color: AppColors.textPrimary,
          ),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          dowTextFormatter: (date, _) =>
              const ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'][date.weekday - 1],
          weekdayStyle: const TextStyle(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
          weekendStyle: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
        calendarStyle: CalendarStyle(
          markerDecoration: const BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
          ),
          selectedDecoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          todayDecoration: BoxDecoration(
            color: AppColors.primarySoft,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 1.2),
          ),
          todayTextStyle: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        onDaySelected: (selectedDay, focusedDay) {
          if (!isSameDay(_selectedDay, selectedDay)) {
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
            });
            _fetchDayBookings(selectedDay);
          }
        },
        onPageChanged: (focusedDay) {
          setState(() => _focusedDay = focusedDay);
          _fetchMonthBookings(focusedDay);
        },
        eventLoader: _getEventsForDay,
      ),
    );
  }

  Widget _buildListHeader() {
    final String dateLabel = DateFormat(
      'dd/MM/yyyy',
    ).format(_selectedDay ?? DateTime.now());

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Đơn đặt phòng trong ngày',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              Text(
                dateLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          TextButton(
            onPressed: () {
              final int targetTab = _selectedDayBookings.isNotEmpty
                  ? CalendarDetailScreen.tabIndexForStatus(
                      _selectedDayBookings.first.status,
                    )
                  : 1;
              context.push('/calendar_detail?tab=$targetTab');
            },
            child: const Text('Xem chi tiết'),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingList(List<BookingSummary> bookings) {
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(
              Icons.calendar_today_outlined,
              size: 46,
              color: AppColors.textMuted,
            ),
            SizedBox(height: 10),
            Text(
              'Không có lịch trình nhận phòng trong ngày này',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      itemCount: bookings.length,
      itemBuilder: (context, index) => _buildBookingItem(bookings[index]),
    );
  }

  int _calculateNights(DateTime? checkIn, DateTime? checkOut) {
    if (checkIn == null || checkOut == null) return 1;
    final start = DateTime(checkIn.year, checkIn.month, checkIn.day);
    final end = DateTime(checkOut.year, checkOut.month, checkOut.day);
    final diff = end.difference(start).inDays;
    return diff > 0 ? diff : 1;
  }

  Widget _buildBookingItem(BookingSummary booking) {
    final Color statusColor = _getStatusColor(booking.status);
    final bool hasHotelName = booking.accommodationName != null &&
        booking.accommodationName!.trim().isNotEmpty;
    final String hotelTitle = hasHotelName
        ? booking.accommodationName!.trim()
        : 'Đơn đặt phòng #${booking.bookingId}';

    final List<String> roomParts = [];
    if (booking.roomTypeName != null &&
        booking.roomTypeName!.trim().isNotEmpty) {
      roomParts.add(booking.roomTypeName!.trim());
    }
    if (booking.roomNumber != null && booking.roomNumber!.trim().isNotEmpty) {
      roomParts.add('Phòng ${booking.roomNumber!.trim()}');
    }
    final String? roomSubtitle = roomParts.isNotEmpty
        ? roomParts.join(' · ')
        : (booking.customerName.trim().isNotEmpty
            ? 'Khách: ${booking.customerName.trim()}'
            : null);

    final String priceLabel =
        '${NumberFormat('#,###', 'vi').format(booking.finalPrice.round())} đ';

    final int nights = _calculateNights(booking.checkInAt, booking.checkOutAt);
    final String? scheduleText =
        (booking.checkInAt != null && booking.checkOutAt != null)
            ? '${DateFormat('dd/MM (HH:mm)').format(booking.checkInAt!)} → '
                '${DateFormat('dd/MM (HH:mm)').format(booking.checkOutAt!)}'
            : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            final int targetTab = CalendarDetailScreen.tabIndexForStatus(
              booking.status,
            );
            context.push('/calendar_detail?tab=$targetTab');
          },
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hàng 1: Tên khách sạn + Badge trạng thái (không icon để tối đa chiều ngang)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hotelTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                              color: AppColors.textPrimary,
                              height: 1.25,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (roomSubtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              roomSubtitle,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        booking.status.toString(),
                        style: TextStyle(
                          fontSize: 11,
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),

                // Hàng 2: Thời gian nhận – trả phòng & số đêm
                if (scheduleText != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            scheduleText,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$nights đêm',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Hàng 3: Đường kẻ + Mã đơn & Giá tiền + Chi tiết
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (hasHotelName) ...[
                      Text(
                        '#${booking.bookingId}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        priceLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const Text(
                      'Chi tiết',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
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
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(BookingStatusEnum status) {
    switch (status) {
      case BookingStatusEnum.confirmed:
        return AppColors.warningText;
      case BookingStatusEnum.checkIn:
        return AppColors.info;
      case BookingStatusEnum.checkedOut:
        return AppColors.successText;
      case BookingStatusEnum.canceled:
        return AppColors.danger;
      case BookingStatusEnum.waitingForPayment:
        return AppColors.waitingPayment;
      case BookingStatusEnum.expired:
        return AppColors.textMuted;
      case BookingStatusEnum.noShow:
        return AppColors.danger;
    }
  }
}
