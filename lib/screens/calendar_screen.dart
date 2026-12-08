import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/data/enum/booking_status_enum.dart';
import 'package:hotel_booking_app/data/model/booking/booking_summary.dart';
import 'package:hotel_booking_app/data/repositories/booking_repostiory.dart';
import 'package:hotel_booking_app/data/service/booking_service.dart';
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
        status: BookingStatusEnum.pending,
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
        status: BookingStatusEnum.pending,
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
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16.5,
            color: AppColors.textPrimary,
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
            onPressed: () => context.push('/calendar_detail'),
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

  Widget _buildBookingItem(BookingSummary booking) {
    final Color statusColor = _getStatusColor(booking.status);

    return GestureDetector(
      onTap: () => context.push('/calendar_detail'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _getIconData(booking.status),
                color: statusColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.customerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15.5,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'SĐT: ${booking.customerPhone}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  NumberFormat.currency(
                    locale: 'vi',
                    symbol: 'đ',
                  ).format(booking.finalPrice),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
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
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(BookingStatusEnum status) {
    switch (status) {
      case BookingStatusEnum.pending:
        return AppColors.warningText;
      case BookingStatusEnum.checkIn:
        return AppColors.info;
      case BookingStatusEnum.checkedOut:
        return AppColors.successText;
      case BookingStatusEnum.canceled:
        return AppColors.danger;
      case BookingStatusEnum.waitingForPayment:
        return AppColors.waitingPayment;
    }
  }

  IconData _getIconData(BookingStatusEnum status) {
    switch (status) {
      case BookingStatusEnum.pending:
        return Icons.access_time_rounded;
      case BookingStatusEnum.checkIn:
        return Icons.login_rounded;
      case BookingStatusEnum.checkedOut:
        return Icons.logout_rounded;
      case BookingStatusEnum.canceled:
        return Icons.cancel_outlined;
      case BookingStatusEnum.waitingForPayment:
        return Icons.payment_rounded;
    }
  }
}
