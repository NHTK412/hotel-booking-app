import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/app_router.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:intl/intl.dart';

class BookingScreen extends StatefulWidget {
  final BookingParams bookingParams;

  const BookingScreen({super.key, required this.bookingParams});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _dateCheckInController = TextEditingController();
  final TextEditingController _dateCheckOutController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  late DateTime _checkInDate;
  late DateTime _checkOutDate;

  static const String _checkInTime = '14:00';
  static const String _checkOutTime = '12:00';

  DateTime _onlyDate(DateTime date) => DateTime(date.year, date.month, date.day);

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _checkInDate = _onlyDate(now);
    _checkOutDate = _checkInDate.add(const Duration(days: 1));
    _updateDateFields();
  }

  @override
  void dispose() {
    _dateCheckInController.dispose();
    _dateCheckOutController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _updateDateFields() {
    _dateCheckInController.text = DateFormat('dd/MM/yyyy').format(_checkInDate);
    _dateCheckOutController.text = DateFormat(
      'dd/MM/yyyy',
    ).format(_checkOutDate);
  }

  int get _nights {
    final int days = _onlyDate(
      _checkOutDate,
    ).difference(_onlyDate(_checkInDate)).inDays;
    return days > 0 ? days : 1;
  }

  double get _totalAmount {
    final double original = widget.bookingParams.originalPrice;
    final double discountPercent = widget.bookingParams.discountedPrice;
    final double pricePerNight = original * (1 - (discountPercent / 100));
    return pricePerNight * _nights;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Thông tin đặt phòng'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildRoomSummaryCard(),
              const SizedBox(height: 16),
              _buildDateCard(),
              const SizedBox(height: 16),
              _buildGuestInfoCard(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomSummaryBar(),
    );
  }

  Widget _buildRoomSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.bed_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.bookingParams.roomTypeName.isNotEmpty
                      ? widget.bookingParams.roomTypeName
                      : 'Hạng phòng đã chọn',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.bookingParams.accommodationName} · Nhận $_checkInTime · Trả $_checkOutTime',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateCard() {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Thời gian lưu trú',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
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
                  '$_nights đêm',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildDateInput(
                  'Ngày nhận phòng',
                  _dateCheckInController,
                  true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildDateInput(
                  'Ngày trả phòng',
                  _dateCheckOutController,
                  false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGuestInfoCard() {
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
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          _buildTextField(
            'Họ và tên',
            'Nhập họ tên đầy đủ',
            Icons.person_outline_rounded,
            _nameController,
          ),
          const SizedBox(height: 14),
          _buildTextField(
            'Số điện thoại',
            'Nhập số điện thoại liên hệ',
            Icons.phone_android_rounded,
            _phoneController,
            type: TextInputType.phone,
          ),
          const SizedBox(height: 14),
          _buildTextField(
            'Email nhận xác nhận',
            'Nhập địa chỉ email',
            Icons.email_outlined,
            _emailController,
            type: TextInputType.emailAddress,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomSummaryBar() {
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
              _buildPriceRow(
                'Đơn giá / đêm',
                '${formatter.format(widget.bookingParams.originalPrice)} đ',
              ),
              if (widget.bookingParams.discountedPrice > 0) ...[
                const SizedBox(height: 6),
                _buildPriceRow(
                  'Ưu đãi giảm giá',
                  '-${formatter.format(widget.bookingParams.discountedPrice)}%',
                  valueColor: AppColors.danger,
                ),
              ],
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: AppColors.border),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tạm tính ($_nights đêm)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${formatter.format(_totalAmount)} đ',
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
                height: 50,
                child: ElevatedButton(
                  onPressed: _handleBooking,
                  child: const Text('Tiếp tục thanh toán'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleBooking() {
    if (_formKey.currentState!.validate()) {
      final BookingParams finalParams = widget.bookingParams.copyWith(
        customerName: _nameController.text.trim(),
        customerPhone: _phoneController.text.trim(),
        customerEmail: _emailController.text.trim(),
        checkInDate: _checkInDate,
        checkOutDate: _checkOutDate,
        checkInTime: _checkInTime,
        checkOutTime: _checkOutTime,
      );
      context.push('/payment', extra: finalParams);
    }
  }

  Widget _buildPriceRow(
    String label,
    String value, {
    Color valueColor = AppColors.textSecondary,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }

  Widget _buildDateInput(
    String label,
    TextEditingController controller,
    bool isCheckIn,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          readOnly: true,
          onTap: () => _pickDate(isCheckIn),
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppColors.textPrimary,
          ),
          decoration: const InputDecoration(
            prefixIcon: Icon(
              Icons.calendar_today_rounded,
              color: AppColors.primary,
              size: 18,
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 13),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate(bool isCheckIn) async {
    final initialDate = isCheckIn ? _checkInDate : _checkOutDate;
    final firstDate = isCheckIn
        ? DateTime.now()
        : _checkInDate.add(const Duration(days: 1));

    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(firstDate) ? firstDate : initialDate,
      firstDate: firstDate,
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        final normalized = _onlyDate(picked);
        if (isCheckIn) {
          _checkInDate = normalized;
          if (!_checkOutDate.isAfter(_checkInDate)) {
            _checkOutDate = _checkInDate.add(const Duration(days: 1));
          }
        } else {
          _checkOutDate = normalized;
        }
        _updateDateFields();
      });
    }
  }

  Widget _buildTextField(
    String label,
    String hint,
    IconData icon,
    TextEditingController controller, {
    TextInputType type = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: type,
          validator: (v) {
            if (v == null || v.trim().isEmpty) {
              return 'Vui lòng nhập $label';
            }
            if (type == TextInputType.emailAddress && !v.contains('@')) {
              return 'Địa chỉ email không hợp lệ';
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
          ),
        ),
      ],
    );
  }
}
