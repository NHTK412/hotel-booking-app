import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/app_router.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/core/utils/media_url_resolver.dart';
import 'package:hotel_booking_app/data/enum/amenity_enum.dart';
import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/model/review/review_summary.dart';
import 'package:hotel_booking_app/data/model/roomtype/room_type_detail.dart';
import 'package:hotel_booking_app/data/repositories/review_repository.dart';
import 'package:hotel_booking_app/data/repositories/room_type_repository.dart';
import 'package:hotel_booking_app/data/service/review_service.dart';
import 'package:hotel_booking_app/data/service/room_type_service.dart';
import 'package:intl/intl.dart';
import 'package:readmore/readmore.dart';
import 'package:url_launcher/url_launcher.dart';

class RoomDetailScreen extends StatefulWidget {
  final int roomTypeId;

  const RoomDetailScreen({super.key, required this.roomTypeId});

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  static const Color _primaryColor = AppColors.primary;
  static const Color _surfaceSoft = AppColors.surfaceSoft;
  static const Color _borderColor = AppColors.border;
  static const Color _textPrimary = AppColors.textPrimary;
  static const Color _textSecondary = AppColors.textSecondary;

  late Future<ApiResponse<RoomTypeDetail>> _roomDetailFuture;
  final RoomTypeRepository _roomTypeRepository = RoomTypeRepository(
    RoomTypeService(),
  );
  final PageController _galleryController = PageController();
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _roomDetailFuture = _roomTypeRepository.getRoomTypeById(widget.roomTypeId);
  }

  @override
  void dispose() {
    _galleryController.dispose();
    super.dispose();
  }

  List<String> _buildGalleryImages(RoomTypeDetail detail) {
    final List<String> all = [];
    if (detail.image != null && detail.image!.trim().isNotEmpty) {
      all.add(detail.image!.trim());
    }
    for (final img in detail.imagesPreview) {
      final trimmed = img.trim();
      if (trimmed.isNotEmpty && !all.contains(trimmed)) {
        all.add(trimmed);
      }
    }
    return all;
  }

  void _openFullScreenGallery(List<String> images, int initialIndex) {
    if (images.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _FullScreenGalleryPage(
          images: images,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FutureBuilder<ApiResponse<RoomTypeDetail>>(
        future: _roomDetailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _primaryColor),
            );
          }

          if (snapshot.hasError) {
            return _buildErrorState(
              'Không thể tải thông tin phòng. Vui lòng thử lại.',
            );
          }

          final roomTypeDetail = snapshot.data?.data;
          if (roomTypeDetail == null) {
            return _buildErrorState('Không tìm thấy thông tin phòng.');
          }

          final galleryImages = _buildGalleryImages(roomTypeDetail);

          return Scaffold(
            backgroundColor: Colors.white,
            body: CustomScrollView(
              slivers: [
                _buildHeroSliverAppBar(roomTypeDetail, galleryImages),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTitleAndLocation(roomTypeDetail),
                        const SizedBox(height: 18),
                        _buildHighlightsStrip(roomTypeDetail),
                        const SizedBox(height: 24),
                        const Divider(height: 1, color: _borderColor),
                        const SizedBox(height: 22),
                        _buildAmenitiesSection(roomTypeDetail.amenities),
                        const SizedBox(height: 24),
                        const Divider(height: 1, color: _borderColor),
                        const SizedBox(height: 22),
                        _buildDescriptionSection(
                          roomTypeDetail.description ??
                              'Chưa có mô tả chi tiết cho hạng phòng này.',
                        ),
                        const SizedBox(height: 24),
                        _buildStayPolicyCard(),
                        const SizedBox(height: 26),
                        ReviewSection(roomTypeId: widget.roomTypeId),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: _buildStickyBottomBar(roomTypeDetail),
          );
        },
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.hotel_outlined,
                      size: 56,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        color: _textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _roomDetailFuture = _roomTypeRepository
                              .getRoomTypeById(widget.roomTypeId);
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  SliverAppBar _buildHeroSliverAppBar(
    RoomTypeDetail detail,
    List<String> galleryImages,
  ) {
    final bool hasImages = galleryImages.isNotEmpty;
    final int totalImages = hasImages ? galleryImages.length : 1;
    final int safeIndex = _currentImageIndex.clamp(0, totalImages - 1);

    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      stretch: true,
      backgroundColor: Colors.white,
      foregroundColor: _textPrimary,
      elevation: 0.5,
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
              color: _textPrimary,
            ),
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (hasImages)
              PageView.builder(
                controller: _galleryController,
                itemCount: galleryImages.length,
                onPageChanged: (index) {
                  setState(() => _currentImageIndex = index);
                },
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () => _openFullScreenGallery(galleryImages, index),
                    child: Image.network(
                      MediaUrlResolver.resolve(galleryImages[index]),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (_, __, ___) => _buildImagePlaceholder(),
                    ),
                  );
                },
              )
            else
              _buildImagePlaceholder(),

            // Gradient nhẹ phía trên để nút Back luôn rõ
            IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.34),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.28),
                    ],
                    stops: const [0.0, 0.4, 1.0],
                  ),
                ),
              ),
            ),

            // Chỉ số ảnh (VD: 1 / 5) + gợi ý bấm phóng to
            if (hasImages)
              Positioned(
                right: 16,
                bottom: 16,
                child: GestureDetector(
                  onTap: () => _openFullScreenGallery(galleryImages, safeIndex),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${safeIndex + 1} / ${galleryImages.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Chấm chỉ báo trang ở giữa dưới
            if (galleryImages.length > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: 18,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    galleryImages.length.clamp(0, 6),
                    (index) {
                      final isActive = index == safeIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isActive ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: const Color(0xFFE2E8F0),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bed_outlined, size: 52, color: Colors.grey),
            SizedBox(height: 8),
            Text(
              'Chưa có hình ảnh phòng',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleAndLocation(RoomTypeDetail roomType) {
    final int stars = (roomType.star ?? 0).clamp(0, 5);
    final bool hasDiscount =
        roomType.discount != null && roomType.discount! > 0;
    final String? discountBadge = roomType.getDiscountString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stars > 0 || hasDiscount)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (stars > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFD97706),
                          size: 15,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$stars sao',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (hasDiscount && discountBadge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      'Ưu đãi $discountBadge',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        Text(
          roomType.name ?? 'Hạng phòng tiêu chuẩn',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: _textPrimary,
            height: 1.25,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),
        _buildAddressCard(roomType),
      ],
    );
  }

  Future<void> _openGoogleMaps(RoomTypeDetail roomType) async {
    final String address = (roomType.localtion ?? '').trim();
    if (address.isEmpty) return;

    final Uri mapsUri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}',
    );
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

  Widget _buildAddressCard(RoomTypeDetail roomType) {
    final String address =
        (roomType.localtion != null && roomType.localtion!.trim().isNotEmpty)
        ? roomType.localtion!.trim()
        : 'Chưa cập nhật địa chỉ';
    final bool hasAddress = address != 'Chưa cập nhật địa chỉ';

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: hasAddress ? () => _openGoogleMaps(roomType) : null,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: _primaryColor,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  address,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: _textSecondary,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (hasAddress) ...[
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

  Widget _buildHighlightsStrip(RoomTypeDetail detail) {
    final int bedrooms = detail.bedroom ?? 1;
    final int capacity = detail.capacity ?? 2;
    final int stars = (detail.star ?? 0).clamp(0, 5);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: _surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _buildHighlightItem(
                icon: Icons.bed_outlined,
                value: '$bedrooms phòng ngủ',
                label: 'Không gian',
              ),
            ),
            const VerticalDivider(width: 1, thickness: 1, color: _borderColor),
            Expanded(
              child: _buildHighlightItem(
                icon: Icons.people_outline_rounded,
                value: 'Tối đa $capacity khách',
                label: 'Sức chứa',
              ),
            ),
            const VerticalDivider(width: 1, thickness: 1, color: _borderColor),
            Expanded(
              child: _buildHighlightItem(
                icon: Icons.verified_outlined,
                value: stars > 0 ? '$stars.0 / 5' : 'Mới mở',
                label: 'Tiêu chuẩn',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHighlightItem({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: _primaryColor),
        const SizedBox(height: 6),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11.5,
            color: _textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildAmenitiesSection(List<AmenityEnum> amenities) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tiện ích phòng',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        if (amenities.isEmpty)
          const Text(
            'Chưa cập nhật danh sách tiện ích.',
            style: TextStyle(color: _textSecondary, fontSize: 14),
          )
        else
          Column(
            children: [
              for (int i = 0; i < amenities.length; i += 2)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: i + 2 < amenities.length ? 12 : 0,
                  ),
                  child: Row(
                    children: [
                      Expanded(child: _buildAmenityTile(amenities[i])),
                      const SizedBox(width: 12),
                      Expanded(
                        child: i + 1 < amenities.length
                            ? _buildAmenityTile(amenities[i + 1])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildAmenityTile(AmenityEnum item) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _surfaceSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(item.iconData, color: _primaryColor, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.amenityName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textPrimary,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection(String description) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mô tả phòng',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        ReadMoreText(
          description,
          textAlign: TextAlign.left,
          trimMode: TrimMode.Line,
          trimLines: 4,
          colorClickableText: _primaryColor,
          trimCollapsedText: ' Xem thêm',
          trimExpandedText: ' Thu gọn',
          moreStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _primaryColor,
          ),
          lessStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _primaryColor,
          ),
          style: const TextStyle(
            fontSize: 14.5,
            color: _textSecondary,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildStayPolicyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chính sách lưu trú',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
          SizedBox(height: 12),
          _PolicyRow(
            icon: Icons.schedule_rounded,
            title: 'Giờ nhận & trả phòng',
            subtitle: 'Nhận phòng từ 14:00 · Trả phòng trước 12:00',
          ),
          SizedBox(height: 10),
          _PolicyRow(
            icon: Icons.event_available_rounded,
            title: 'Hủy phòng linh hoạt',
            subtitle: 'Hỗ trợ hoàn tiền tự động vào ví theo chính sách đơn đặt',
          ),
          SizedBox(height: 10),
          _PolicyRow(
            icon: Icons.shield_outlined,
            title: 'Thanh toán an toàn',
            subtitle: 'Hỗ trợ thanh toán trực tuyến qua VNPay và Ví nội bộ',
          ),
        ],
      ),
    );
  }

  Widget _buildStickyBottomBar(RoomTypeDetail roomTypeDetail) {
    final bool hasDiscount =
        roomTypeDetail.discount != null && roomTypeDetail.discount! > 0;
    final String originalPrice = roomTypeDetail.getOriginalPriceToString();
    final String finalPrice = roomTypeDetail.getFinalPriceToString();
    final String? discountBadge = roomTypeDetail.getDiscountString();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: _borderColor)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            offset: const Offset(0, -4),
            blurRadius: 14,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasDiscount)
                      Row(
                        children: [
                          if (discountBadge != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                discountBadge,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                            ),
                          Flexible(
                            child: Text(
                              '$originalPrice đ',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 2),
                    RichText(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '$finalPrice đ',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: _primaryColor,
                            ),
                          ),
                          const TextSpan(
                            text: ' / đêm',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              BookingButton(
                roomTypeId: widget.roomTypeId,
                accommodationId: roomTypeDetail.accommodationId,
                price: roomTypeDetail.price ?? 0,
                accommodationName:
                    (roomTypeDetail.localtion != null &&
                        roomTypeDetail.localtion!.trim().isNotEmpty)
                    ? roomTypeDetail.localtion!.trim()
                    : (roomTypeDetail.name ?? 'Chỗ nghỉ'),
                roomTypeName: roomTypeDetail.name ?? '',
                discountedPrice: roomTypeDetail.discount ?? 0,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicyRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _PolicyRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: const Color(0xFF1E40AF)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF475569),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FullScreenGalleryPage extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const _FullScreenGalleryPage({
    required this.images,
    required this.initialIndex,
  });

  @override
  State<_FullScreenGalleryPage> createState() => _FullScreenGalleryPageState();
}

class _FullScreenGalleryPageState extends State<_FullScreenGalleryPage> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Ảnh phòng (${_currentIndex + 1}/${widget.images.length})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.images.length,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        itemBuilder: (context, index) {
          return InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.0,
            child: Center(
              child: Image.network(
                MediaUrlResolver.resolve(widget.images[index]),
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.broken_image_outlined,
                  size: 64,
                  color: Colors.white54,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ReviewSection extends StatefulWidget {
  final int roomTypeId;

  const ReviewSection({super.key, required this.roomTypeId});

  @override
  State<ReviewSection> createState() => _ReviewSectionState();
}

class _ReviewSectionState extends State<ReviewSection> {
  static const Color _primaryColor = Color(0xFF1E40AF);
  late Future<ApiResponse<List<ReviewSummary>>> _reviewsFuture;
  final ReviewRepository _reviewRepository = ReviewRepository(
    reviewService: ReviewService(),
  );

  @override
  void initState() {
    super.initState();
    _reviewsFuture = _reviewRepository.fetchReviews(
      roomType: widget.roomTypeId,
      page: 0,
      size: 5,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Đánh giá từ khách lưu trú',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            TextButton(
              onPressed: () {
                context.push('/reviews', extra: widget.roomTypeId);
              },
              style: TextButton.styleFrom(
                foregroundColor: _primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text(
                'Xem tất cả',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        FutureBuilder<ApiResponse<List<ReviewSummary>>>(
          future: _reviewsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: CircularProgressIndicator(color: _primaryColor),
                ),
              );
            }
            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Không thể tải danh sách đánh giá.',
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              );
            }

            final reviews = snapshot.data?.data ?? [];
            if (reviews.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Text(
                  'Chưa có đánh giá nào cho hạng phòng này.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 13.5),
                ),
              );
            }

            return Column(
              children: reviews
                  .map(
                    (review) => _buildReviewItem(
                      review.userFullName,
                      review.userImage,
                      review.rating,
                      review.comment,
                      DateFormat('dd/MM/yyyy').format(review.createdAt),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildReviewItem(
    String name,
    String? avatar,
    int rating,
    String comment,
    String date,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundImage: avatar != null && avatar.isNotEmpty
                    ? NetworkImage(MediaUrlResolver.resolve(avatar))
                    : null,
                radius: 19,
                backgroundColor: const Color(0xFFE2E8F0),
                child: avatar == null || avatar.isEmpty
                    ? const Icon(
                        Icons.person,
                        color: Color(0xFF64748B),
                        size: 20,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      date,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '$rating',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            comment,
            style: const TextStyle(
              color: Color(0xFF334155),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class BookingButton extends StatelessWidget {
  final int roomTypeId;
  final int? accommodationId;
  final double price;
  final String accommodationName;
  final String roomTypeName;
  final double discountedPrice;

  const BookingButton({
    super.key,
    required this.roomTypeId,
    this.accommodationId,
    required this.price,
    required this.accommodationName,
    required this.roomTypeName,
    required this.discountedPrice,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ElevatedButton(
        onPressed: () {
          context.push(
            '/booking',
            extra: BookingParams(
              roomTypeId: roomTypeId,
              accommodationId: accommodationId,
              originalPrice: price,
              accommodationName: accommodationName,
              roomTypeName: roomTypeName,
              discountedPrice: discountedPrice,
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          backgroundColor: const Color(0xFF1E40AF),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        child: const Text(
          'Đặt phòng ngay',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
