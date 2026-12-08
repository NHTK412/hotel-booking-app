import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/app_router.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/data/model/user/user_response.dart';
import 'package:hotel_booking_app/data/repositories/user_repository.dart';
import 'package:hotel_booking_app/data/service/user_service.dart';
import 'package:intl/intl.dart';

class BookingScreen extends StatefulWidget {
  final BookingParams bookingParams;

  const BookingScreen({super.key, required this.bookingParams});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  static final RegExp _vnPhoneRegex = RegExp(r'^(0|\+84)[35789][0-9]{8}$');
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final UserRepository _userRepository = UserRepository(UserService());

  final TextEditingController _dateCheckInController = TextEditingController();
  final TextEditingController _dateCheckOutController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  late DateTime _checkInDate;
  late DateTime _checkOutDate;

  UserResponse? _profileUser;
  bool _isLoadingProfile = true;
  bool _isEditingGuestInfo = false;
  bool _profileMissingPhone = false;
  bool _savePhoneToProfile = true;
  bool _isSubmitting = false;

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
    _loadCurrentUserProfile();
  }

  Future<void> _loadCurrentUserProfile() async {
    try {
      final response = await _userRepository.getCurrentUser();
      if (!mounted) return;

      final user = response.data;
      if (user != null) {
        final String name = (user.name ?? '').trim();
        final String phone = (user.phone ?? '').trim();
        final String email = (user.email ?? '').trim();

        _nameController.text = name;
        _phoneController.text = phone;
        _emailController.text = email;

        final bool missingNameOrEmail = name.isEmpty || email.isEmpty;
        final bool missingPhone =
            phone.isEmpty || !_vnPhoneRegex.hasMatch(phone);

        setState(() {
          _profileUser = user;
          _profileMissingPhone = phone.isEmpty;
          _isEditingGuestInfo = missingNameOrEmail;
          _isLoadingProfile = false;
        });

        // Nếu hồ sơ có SĐT nhưng sai định dạng VN, mở ô SĐT để khách chỉnh
        if (!missingNameOrEmail && missingPhone && phone.isNotEmpty) {
          setState(() => _profileMissingPhone = true);
        }
        return;
      }
    } catch (_) {
      // Nếu không tải được hồ sơ, cho khách nhập tay bình thường
    }

    if (!mounted) return;
    setState(() {
      _isLoadingProfile = false;
      _isEditingGuestInfo = true;
    });
  }

  void _restoreFromProfile() {
    final user = _profileUser;
    if (user == null) return;
    setState(() {
      _nameController.text = (user.name ?? '').trim();
      _phoneController.text = (user.phone ?? '').trim();
      _emailController.text = (user.email ?? '').trim();
      if (_nameController.text.isNotEmpty &&
          _emailController.text.isNotEmpty &&
          _vnPhoneRegex.hasMatch(_phoneController.text)) {
        _isEditingGuestInfo = false;
      }
    });
  }

  bool get _hasValidNameAndEmail =>
      _nameController.text.trim().isNotEmpty &&
      _emailRegex.hasMatch(_emailController.text.trim());

  bool get _hasValidCompleteGuestInfo =>
      _hasValidNameAndEmail &&
      _vnPhoneRegex.hasMatch(_phoneController.text.trim());

  bool get _isUsingOwnAccountEmail {
    final profileEmail = (_profileUser?.email ?? '').trim().toLowerCase();
    return profileEmail.isNotEmpty &&
        _emailController.text.trim().toLowerCase() == profileEmail;
  }

  bool get _isModifiedFromProfile {
    final user = _profileUser;
    if (user == null) return false;
    return _nameController.text.trim() != (user.name ?? '').trim() ||
        _emailController.text.trim() != (user.email ?? '').trim() ||
        ((user.phone ?? '').trim().isNotEmpty &&
            _phoneController.text.trim() != (user.phone ?? '').trim());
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
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
      width: double.infinity,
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
              const Expanded(
                child: Text(
                  'Thông tin khách nhận phòng',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (!_isLoadingProfile)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isEditingGuestInfo && _isModifiedFromProfile)
                      TextButton(
                        onPressed: _restoreFromProfile,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          minimumSize: const Size(44, 36),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Mặc định',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    TextButton(
                      onPressed: () {
                        if (_isEditingGuestInfo) {
                          if (_formKey.currentState?.validate() ?? false) {
                            setState(() => _isEditingGuestInfo = false);
                          }
                        } else {
                          setState(() => _isEditingGuestInfo = true);
                        }
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: const Size(48, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        _isEditingGuestInfo ? 'Xong' : 'Thay đổi',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_isLoadingProfile)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Đang tải thông tin từ hồ sơ của bạn...',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else if (_isEditingGuestInfo)
            _buildGuestEditForm()
          else
            _buildGuestSummaryView(),
        ],
      ),
    );
  }

  Widget _buildGuestSummaryView() {
    final bool needsPhoneInput =
        _profileMissingPhone ||
        !_vnPhoneRegex.hasMatch(_phoneController.text.trim());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryRow(
                Icons.person_outline_rounded,
                _nameController.text.trim(),
                isPrimary: true,
              ),
              const SizedBox(height: 8),
              _buildSummaryRow(
                Icons.email_outlined,
                _emailController.text.trim(),
              ),
              if (!needsPhoneInput) ...[
                const SizedBox(height: 8),
                _buildSummaryRow(
                  Icons.phone_android_rounded,
                  _phoneController.text.trim(),
                ),
              ],
            ],
          ),
        ),
        if (needsPhoneInput) ...[
          const SizedBox(height: 14),
          _buildTextField(
            'Số điện thoại liên hệ',
            'Nhập số điện thoại liên hệ',
            Icons.phone_android_rounded,
            _phoneController,
            type: TextInputType.phone,
            isRequired: true,
          ),
          if (_profileUser != null && _isUsingOwnAccountEmail)
            _buildSavePhoneCheckbox(),
        ],
      ],
    );
  }

  Widget _buildSummaryRow(
    IconData icon,
    String text, {
    bool isPrimary = false,
  }) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text.isNotEmpty ? text : 'Chưa cập nhật',
            style: TextStyle(
              fontSize: isPrimary ? 14.5 : 13.5,
              fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w500,
              color: isPrimary
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildGuestEditForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(
          'Họ và tên',
          'Nhập họ tên đầy đủ',
          Icons.person_outline_rounded,
          _nameController,
          isRequired: true,
        ),
        const SizedBox(height: 14),
        _buildTextField(
          'Số điện thoại',
          'Nhập số điện thoại liên hệ',
          Icons.phone_android_rounded,
          _phoneController,
          type: TextInputType.phone,
          isRequired: true,
        ),
        const SizedBox(height: 14),
        _buildTextField(
          'Email nhận xác nhận',
          'Nhập địa chỉ email',
          Icons.email_outlined,
          _emailController,
          type: TextInputType.emailAddress,
          isRequired: true,
        ),
        if (_profileMissingPhone &&
            _profileUser != null &&
            _isUsingOwnAccountEmail) ...[
          const SizedBox(height: 6),
          _buildSavePhoneCheckbox(),
        ],
      ],
    );
  }

  Widget _buildSavePhoneCheckbox() {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _savePhoneToProfile = !_savePhoneToProfile),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _savePhoneToProfile,
                  activeColor: AppColors.primary,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: (val) {
                    setState(() => _savePhoneToProfile = val ?? true);
                  },
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Lưu số điện thoại vào hồ sơ cho lần đặt sau',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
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
                  onPressed: (_isLoadingProfile || _isSubmitting)
                      ? null
                      : _handleBooking,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Tiếp tục thanh toán'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleBooking() async {
    FocusManager.instance.primaryFocus?.unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (!_hasValidCompleteGuestInfo) {
      setState(() => _isEditingGuestInfo = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _formKey.currentState?.validate();
      });
      return;
    }

    final String name = _nameController.text.trim();
    final String phone = _phoneController.text.trim();
    final String email = _emailController.text.trim();

    if (_profileMissingPhone &&
        _savePhoneToProfile &&
        _profileUser != null &&
        _isUsingOwnAccountEmail) {
      setState(() => _isSubmitting = true);
      try {
        await _userRepository.updatePhoneInProfile(
          currentUser: _profileUser!,
          phone: phone,
        );
        _profileMissingPhone = false;
      } catch (_) {
        // Không chặn luồng đặt phòng nếu cập nhật hồ sơ ngầm thất bại
      } finally {
        if (mounted) setState(() => _isSubmitting = false);
      }
    }

    if (!mounted) return;

    final BookingParams finalParams = widget.bookingParams.copyWith(
      customerName: name,
      customerPhone: phone,
      customerEmail: email,
      checkInDate: _checkInDate,
      checkOutDate: _checkOutDate,
      checkInTime: _checkInTime,
      checkOutTime: _checkOutTime,
    );
    context.push('/payment', extra: finalParams);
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
    bool isRequired = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
            children: isRequired
                ? const [
                    TextSpan(
                      text: ' *',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ]
                : const [],
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: type,
          onChanged: (_) {
            if (_isEditingGuestInfo) {
              setState(() {});
            }
          },
          validator: (v) {
            final String value = (v ?? '').trim();
            if (value.isEmpty) {
              return 'Vui lòng nhập $label';
            }
            if (type == TextInputType.phone && !_vnPhoneRegex.hasMatch(value)) {
              return 'Số điện thoại không đúng định dạng Việt Nam';
            }
            if (type == TextInputType.emailAddress &&
                !_emailRegex.hasMatch(value)) {
              return 'Địa chỉ email không hợp lệ';
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
