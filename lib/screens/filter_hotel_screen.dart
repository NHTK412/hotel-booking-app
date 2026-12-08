import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/core/utils/media_url_resolver.dart';
import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/model/roomtype/room_type_summary.dart';
import 'package:hotel_booking_app/data/repositories/room_type_repository.dart';
import 'package:hotel_booking_app/data/service/room_type_service.dart';
import 'package:intl/intl.dart';

class FilterHotelScreen extends StatefulWidget {
  const FilterHotelScreen({super.key});

  @override
  State<FilterHotelScreen> createState() => _FilterHotelScreenState();
}

class _FilterHotelScreenState extends State<FilterHotelScreen> {
  final RoomTypeService _roomTypeService = RoomTypeService();
  final ScrollController _scrollController = ScrollController();

  String _location = 'Chọn điểm đến';
  int _locationId = 0;
  List<RoomTypeSummary> _roomTypes = [];

  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _errorMessage;
  bool _hasMore = true;
  int _currentPage = 0;
  static const int _pageSize = 10;

  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime.now(),
    end: DateTime.now().add(const Duration(days: 1)),
  );

  int _rooms = 1;
  int _guests = 2;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchRoomTypes({bool loadMore = false}) async {
    if (!loadMore && _isLoading) return;
    if (loadMore && (_isLoadingMore || !_hasMore)) return;

    final int targetPage = loadMore ? _currentPage + 1 : 1;
    final String checkInDate = DateFormat(
      'yyyy-MM-dd',
    ).format(_selectedDateRange.start);
    final String checkOutDate = DateFormat(
      'yyyy-MM-dd',
    ).format(_selectedDateRange.end);

    final int? capacity = (_guests <= 0) ? null : _guests;
    final int? bedrooms = (_rooms <= 0) ? null : _rooms;

    setState(() {
      if (loadMore) {
        _isLoadingMore = true;
      } else {
        _isLoading = true;
        _errorMessage = null;
        _hasMore = true;
      }
    });

    List<RoomTypeSummary> fetchedRoomTypes = [];
    String? error;

    try {
      final ApiResponse<List<RoomTypeSummary>> apiResponse =
          await RoomTypeRepository(_roomTypeService).getAllRoomTypes(
            checkInDate: checkInDate,
            checkOutDate: checkOutDate,
            capacity: capacity,
            bedrooms: bedrooms,
            locationId: _locationId,
            page: targetPage,
            pageSize: _pageSize,
          );

      if (apiResponse.success == true) {
        fetchedRoomTypes = apiResponse.data ?? [];
      } else {
        error = apiResponse.message ?? 'Không thể tải danh sách phòng.';
      }
    } catch (e) {
      error = e.toString();
    }

    if (!mounted) return;

    setState(() {
      if (loadMore) {
        _isLoadingMore = false;
        if (error == null) {
          _roomTypes.addAll(fetchedRoomTypes);
          _currentPage = targetPage;
          _hasMore = fetchedRoomTypes.length >= _pageSize;
        } else {
          _hasMore = false;
        }
      } else {
        _isLoading = false;
        if (error == null) {
          _roomTypes = fetchedRoomTypes;
          _currentPage = targetPage;
          _hasMore = fetchedRoomTypes.length >= _pageSize;
        } else {
          _roomTypes = [];
        }
        _errorMessage = error;
      }
    });

    if (loadMore && error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _roomTypes.isEmpty) return;
    const double threshold = 200;
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - threshold &&
        !_isLoading &&
        !_isLoadingMore &&
        _hasMore) {
      _fetchRoomTypes(loadMore: true);
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _selectedDateRange,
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
      setState(() => _selectedDateRange = picked);
    }
  }

  void _showGuestPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Số phòng & số khách',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildCounterRow('Số phòng ngủ', _rooms, (val) {
                      setModalState(() => _rooms = val);
                      setState(() {});
                    }),
                    const Divider(color: AppColors.border),
                    _buildCounterRow('Số khách', _guests, (val) {
                      setModalState(() => _guests = val);
                      setState(() {});
                    }),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Xác nhận'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCounterRow(
    String title,
    int value,
    ValueChanged<int> onChange,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed: value > 1 ? () => onChange(value - 1) : null,
                icon: Icon(
                  Icons.remove_circle_outline_rounded,
                  color: value > 1 ? AppColors.primary : AppColors.textMuted,
                ),
              ),
              SizedBox(
                width: 32,
                child: Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                onPressed: () => onChange(value + 1),
                icon: const Icon(
                  Icons.add_circle_outline_rounded,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Tìm phòng trống'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/map'),
            tooltip: 'Xem bản đồ',
            icon: const Icon(Icons.map_outlined, color: AppColors.primary),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFilterForm(),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Danh sách phòng trống',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (_roomTypes.isNotEmpty)
                    Text(
                      '${_roomTypes.length} phòng',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (_isLoading)
                const SizedBox(
                  height: 200,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (_errorMessage != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.dangerBorder),
                  ),
                  child: Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                )
              else if (_roomTypes.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 36,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.bed_outlined,
                        size: 48,
                        color: AppColors.textMuted,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Chọn ngày và bấm "Tìm phòng ngay" để xem phòng trống',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  children: [
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _roomTypes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) =>
                          _buildRoomResultCard(_roomTypes[index]),
                    ),
                    if (_isLoadingMore)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterForm() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildFormRow(
            icon: Icons.location_on_rounded,
            label: 'Điểm đến',
            value: _location,
            onTap: () async {
              final Map<String, dynamic>? result = await context.push(
                '/locations',
              );
              if (result != null && mounted) {
                setState(() {
                  _locationId = result['locationId'] as int? ?? 0;
                  _location = (result['label'] as String?) ?? 'Chọn điểm đến';
                });
              }
            },
          ),
          const Divider(height: 24, color: AppColors.border),
          Row(
            children: [
              Expanded(
                child: _buildFormRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Ngày nhận phòng',
                  value: _formatDate(_selectedDateRange.start),
                  onTap: () => _selectDateRange(context),
                ),
              ),
              Container(height: 38, width: 1, color: AppColors.border),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: _buildFormRow(
                    label: 'Ngày trả phòng',
                    value: _formatDate(_selectedDateRange.end),
                    onTap: () => _selectDateRange(context),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: AppColors.border),
          _buildFormRow(
            icon: Icons.people_outline_rounded,
            label: 'Số phòng & khách',
            value: '$_rooms phòng, $_guests khách',
            onTap: () => _showGuestPicker(context),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () => _fetchRoomTypes(),
              icon: const Icon(Icons.search_rounded, size: 20),
              label: const Text('Tìm phòng ngay'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormRow({
    IconData? icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomResultCard(RoomTypeSummary roomType) {
    final bool hasDiscount = roomType.hasDiscount;
    final int stars = roomType.star ?? 0;

    return GestureDetector(
      onTap: () => context.push('/room-type/${roomType.roomTypeId ?? 0}'),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    MediaUrlResolver.resolve(roomType.image),
                    width: 98,
                    height: 98,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 98,
                      height: 98,
                      color: AppColors.surfaceMuted,
                      child: const Icon(
                        Icons.bed_outlined,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
                if (hasDiscount)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        roomType.getDiscountLabel(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          roomType.name ?? 'Hạng phòng',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (stars > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.starSoft,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.starBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: AppColors.star,
                                size: 13,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '$stars',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                  color: AppColors.starText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          roomType.address ?? 'Chưa cập nhật địa chỉ',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (hasDiscount)
                    Text(
                      '${roomType.getOriginalPriceToString()} đ',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '${roomType.getFinalPriceToString()} đ',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const TextSpan(
                          text: ' / đêm',
                          style: TextStyle(
                            color: AppColors.textMuted,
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
      ),
    );
  }
}
