import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/core/utils/media_url_resolver.dart';
import 'package:hotel_booking_app/data/model/accommodation/accommodation_detail.dart';
import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/model/roomtype/room_type_summary.dart';
import 'package:hotel_booking_app/data/repositories/accommodation_repository.dart';
import 'package:hotel_booking_app/data/service/accommodation_service.dart';
import 'package:readmore/readmore.dart';
import 'package:url_launcher/url_launcher.dart';

class HotelListScreen extends StatefulWidget {
  final int accommodationId;

  const HotelListScreen({super.key, required this.accommodationId});

  @override
  State<HotelListScreen> createState() => _HotelListScreenState();
}

class _HotelListScreenState extends State<HotelListScreen> {
  final AccommodationRepository _accommodationRepository =
      AccommodationRepository(AccommodationService());

  AccommodationDetail? _accommodationDetail;
  bool _isLoading = true;
  bool _isUpdatingFavorite = false;

  @override
  void initState() {
    super.initState();
    _fetchAccommodationDetail();
  }

  Future<void> _fetchAccommodationDetail() async {
    try {
      final ApiResponse<AccommodationDetail> response =
          await _accommodationRepository.getAccommodationById(
            widget.accommodationId,
          );
      if (!mounted) return;
      setState(() {
        _accommodationDetail = response.data;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  String _translateType(String? rawType) {
    switch (rawType?.toUpperCase()) {
      case 'HOTEL':
        return 'Khách sạn';
      case 'HOMESTAY':
        return 'Homestay';
      case 'APARTMENT':
        return 'Căn hộ';
      case 'HOSTEL':
        return 'Nhà nghỉ';
      case 'RESORT':
        return 'Khu nghỉ dưỡng';
      default:
        return 'Cơ sở lưu trú';
    }
  }

  Future<void> _toggleFavorite(AccommodationDetail detail) async {
    if (_isUpdatingFavorite || detail.accommodationId == null) return;
    final bool isFav = detail.isFavorite ?? false;

    setState(() => _isUpdatingFavorite = true);
    try {
      final result = await _accommodationRepository
          .updateFavoriteByAccommondationId(detail.accommodationId!, !isFav);
      if (!mounted) return;
      setState(() {
        _accommodationDetail = result.data;
        _isUpdatingFavorite = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUpdatingFavorite = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể cập nhật yêu thích. Vui lòng thử lại.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_accommodationDetail == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Chi tiết chỗ nghỉ'),
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
        ),
        body: const Center(
          child: Text(
            'Không tìm thấy thông tin chỗ nghỉ.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
          ),
        ),
      );
    }

    final detail = _accommodationDetail!;
    final bool isFav = detail.isFavorite ?? false;
    final roomTypes = detail.roomTypes ?? [];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 270,
            pinned: true,
            stretch: true,
            backgroundColor: AppColors.background,
            foregroundColor: AppColors.textPrimary,
            elevation: 0,
            leadingWidth: 64,
            leading: Padding(
              padding: const EdgeInsets.only(left: 14, top: 8, bottom: 8),
              child: Material(
                color: Colors.white.withValues(alpha: 0.92),
                shape: const CircleBorder(),
                elevation: 2,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => context.pop(),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14, top: 8, bottom: 8),
                child: Material(
                  color: Colors.white.withValues(alpha: 0.92),
                  shape: const CircleBorder(),
                  elevation: 2,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _toggleFavorite(detail),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        isFav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isFav
                            ? AppColors.danger
                            : AppColors.textPrimary,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    MediaUrlResolver.resolve(detail.image),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.surfaceMuted,
                      child: const Center(
                        child: Icon(
                          Icons.hotel_outlined,
                          size: 56,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.3),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.25),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildTagChip(
                        icon: Icons.hotel_rounded,
                        label: _translateType(detail.type),
                        bgColor: AppColors.primarySoft,
                        borderColor: AppColors.primaryBorder,
                        fgColor: AppColors.primary,
                      ),
                      if (detail.starRating != null && detail.starRating! > 0)
                        _buildTagChip(
                          icon: Icons.star_rounded,
                          label: '${detail.starRating} sao',
                          bgColor: AppColors.starSoft,
                          borderColor: AppColors.starBorder,
                          fgColor: AppColors.starText,
                          iconColor: AppColors.star,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    detail.accommodationName ?? 'Chỗ nghỉ',
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      height: 1.25,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildAddressCard(detail),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 16),
                  const Text(
                    'Giới thiệu',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ReadMoreText(
                    (detail.description != null &&
                            detail.description!.trim().isNotEmpty)
                        ? detail.description!.trim()
                        : 'Chưa có mô tả chi tiết cho cơ sở lưu trú này.',
                    textAlign: TextAlign.left,
                    trimLines: 3,
                    colorClickableText: AppColors.primary,
                    trimMode: TrimMode.Line,
                    trimCollapsedText: ' Xem thêm',
                    trimExpandedText: ' Thu gọn',
                    moreStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                    lessStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: AppColors.textSecondary,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Lựa chọn hạng phòng',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${roomTypes.length} hạng phòng',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (roomTypes.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Text(
                        'Hiện chưa có hạng phòng nào khả dụng.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: roomTypes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, index) => _buildRoomCard(
                        roomTypes[index],
                        () => context.push(
                          '/room-type/${roomTypes[index].roomTypeId}',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatFullAddress(AccommodationDetail detail) {
    final String addr = (detail.address ?? '').trim();
    final String city = (detail.city ?? '').trim();
    if (addr.isEmpty && city.isEmpty) {
      return 'Chưa cập nhật địa chỉ';
    }
    if (addr.isEmpty) return city;
    if (city.isEmpty || addr.toLowerCase().contains(city.toLowerCase())) {
      return addr;
    }
    return '$addr, $city';
  }

  Future<void> _openGoogleMaps(AccommodationDetail detail) async {
    final double? lat = detail.latitude;
    final double? lng = detail.longitude;
    final String fullAddress = _formatFullAddress(detail);
    final String name = (detail.accommodationName ?? '').trim();

    final Uri mapsUri;
    if (lat != null && lng != null && (lat != 0 || lng != 0)) {
      mapsUri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
      );
    } else {
      final String query = [
        if (name.isNotEmpty) name,
        if (fullAddress != 'Chưa cập nhật địa chỉ') fullAddress,
      ].join(', ');
      mapsUri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
      );
    }

    try {
      final bool launched = await launchUrl(
        mapsUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể mở Google Maps trên thiết bị này.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể mở Google Maps trên thiết bị này.'),
        ),
      );
    }
  }

  Widget _buildAddressCard(AccommodationDetail detail) {
    final String fullAddress = _formatFullAddress(detail);
    final bool hasLocationData =
        fullAddress != 'Chưa cập nhật địa chỉ' ||
        (detail.latitude != null && detail.longitude != null);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: hasLocationData ? () => _openGoogleMaps(detail) : null,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  fullAddress,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (hasLocationData) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.primaryBorder),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.directions_rounded,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Bản đồ',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTagChip({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color borderColor,
    required Color fgColor,
    Color? iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: iconColor ?? fgColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomCard(RoomTypeSummary room, VoidCallback onTap) {
    final int stars = room.star ?? 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(15),
                  ),
                  child: Image.network(
                    MediaUrlResolver.resolve(room.image),
                    width: 118,
                    height: 122,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 118,
                      height: 122,
                      color: AppColors.surfaceMuted,
                      child: const Icon(
                        Icons.bed_outlined,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
                if (room.hasDiscount)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        room.getDiscountLabel(),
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
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            room.name ?? 'Hạng phòng tiêu chuẩn',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 2,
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
                    const SizedBox(height: 10),
                    if (room.hasDiscount)
                      Text(
                        '${room.getOriginalPriceToString()} đ',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: RichText(
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: '${room.getFinalPriceToString()} đ',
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
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
