import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart'
    show Placemark, placemarkFromCoordinates;
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/network/app_client.dart';
import 'package:hotel_booking_app/core/storage/secure_token_storage.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/core/utils/media_url_resolver.dart';
import 'package:hotel_booking_app/data/model/accommodation/accommodation_summary.dart';
import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/repositories/accommodation_repository.dart';
import 'package:hotel_booking_app/data/service/accommodation_service.dart';
import 'package:hotel_booking_app/data/service/location_servider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AccommodationRepository _accommodationRepository =
      AccommodationRepository(AccommodationService());

  late Future<ApiResponse<List<AccommodationSummary>>> _nearbyFuture;
  late Future<ApiResponse<List<AccommodationSummary>>> _popularFuture;
  late Future<Map<String, dynamic>> _locationFuture;

  String currentLocation = 'Đang xác định vị trí...';
  int typeAccommodationSelect = 0;
  int? locationId;

  static const List<Map<String, dynamic>> types = [
    {
      'icon': Icons.hotel_outlined,
      'label': 'Khách sạn',
      'id': 1,
      'json': 'HOTEL',
    },
    {
      'icon': Icons.house_outlined,
      'label': 'Homestay',
      'id': 2,
      'json': 'HOMESTAY',
    },
    {
      'icon': Icons.apartment_outlined,
      'label': 'Căn hộ',
      'id': 3,
      'json': 'APARTMENT',
    },
    {
      'icon': Icons.bed_outlined,
      'label': 'Nhà nghỉ',
      'id': 4,
      'json': 'HOSTEL',
    },
    {
      'icon': Icons.beach_access_outlined,
      'label': 'Khu nghỉ dưỡng',
      'id': 5,
      'json': 'RESORT',
    },
  ];

  String? _toNullIfBlank(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<Map<String, dynamic>> _fetchLocations() async {
    try {
      final Position position = await LocationServider.getCurrentLocation();
      final double latitude = position.latitude;
      final double longitude = position.longitude;

      final List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );

      final Placemark place = placemarks.first;
      final String? sub =
          _toNullIfBlank(place.subAdministrativeArea) ??
          _toNullIfBlank(place.locality);
      String? ad = _toNullIfBlank(place.administrativeArea);
      if (ad != null) {
        ad = ad.replaceAll(RegExp(r'^(Tỉnh|Thành phố)\s*'), '');
      }

      final Map<String, dynamic> queryParameters = {
        'subAdministrativeArea': sub,
        'administrativeArea': ad,
        'longitude': longitude,
        'latitude': latitude,
      }..removeWhere((key, value) => value == null);

      final String? accessToken =
          await SecureTokenStorage.instance.getAccessToken();
      if (accessToken == null || accessToken.isEmpty) {
        return {};
      }

      final response = await ApiClient().dio.get(
        'locations/me',
        queryParameters: queryParameters,
      );

      final data = response.data['data'];
      if (data == null) return {};

      final String label = "${data['districtName']}, ${data['provinceName']}";
      return {'label': label, 'locationId': data['locationId']};
    } on DioException {
      return {};
    } catch (_) {
      return {};
    }
  }

  @override
  void initState() {
    super.initState();
    _nearbyFuture = Future.value(
      ApiResponse(success: true, message: '', code: 200, data: []),
    );
    _popularFuture = Future.value(
      ApiResponse(success: true, message: '', code: 200, data: []),
    );
    _initData();
  }

  Future<void> _initData() async {
    _locationFuture = _fetchLocations();

    try {
      final locationData = await _locationFuture;
      if (!mounted) return;

      if (locationData.containsKey('locationId') &&
          locationData['locationId'] != null) {
        setState(() {
          locationId = locationData['locationId'] as int?;
          currentLocation =
              (locationData['label'] as String?) ?? 'Việt Nam';
          _refreshAccommodationData(locationId);
        });
      } else {
        setState(() {
          locationId = null;
          currentLocation = 'Khám phá toàn quốc';
          _refreshAccommodationData(null);
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        locationId = null;
        currentLocation = 'Khám phá toàn quốc';
        _refreshAccommodationData(null);
      });
    }
  }

  void _refreshAccommodationData(int? locId) {
    final String selectedType = types[typeAccommodationSelect]['json'] as String;
    _nearbyFuture = _accommodationRepository.getAllAccommodations(
      page: 0,
      size: 10,
      sortBy: false,
      type: selectedType,
      locationId: locId,
    );

    _popularFuture = _accommodationRepository.getAllAccommodations(
      page: 0,
      size: 6,
      sortBy: true,
      type: selectedType,
      locationId: locId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _initData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 16),
                _buildSearchTriggerBar(),
                const SizedBox(height: 18),
                _buildCategoryList(),
                const SizedBox(height: 24),
                _buildSectionTitle(
                  title: locationId != null
                      ? 'Gần vị trí của bạn'
                      : 'Gợi ý dành cho bạn',
                  actionLabel: 'Bản đồ',
                  onTap: () => context.push('/map'),
                ),
                const SizedBox(height: 12),
                _buildNearbyList(),
                const SizedBox(height: 24),
                _buildSectionTitle(
                  title: 'Chỗ nghỉ nổi bật',
                  actionLabel: 'Tìm phòng',
                  onTap: () => context.push('/filter'),
                ),
                const SizedBox(height: 12),
                _buildPopularList(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.push('/map'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Vị trí hiện tại',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FutureBuilder<Map<String, dynamic>>(
                    future: _locationFuture,
                    builder: (context, snapshot) {
                      final displayLocation =
                          snapshot.connectionState == ConnectionState.waiting
                          ? 'Đang xác định vị trí...'
                          : currentLocation;
                      return Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: AppColors.primary,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              displayLocation,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _buildHeaderIconButton(
          icon: Icons.map_outlined,
          tooltip: 'Bản đồ khách sạn',
          onTap: () => context.push('/map'),
        ),
        const SizedBox(width: 8),
        _buildHeaderIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Thông báo',
          onTap: () => context.push('/notifications'),
        ),
      ],
    );
  }

  Widget _buildHeaderIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, size: 22, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchTriggerBar() {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/search'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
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
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.search_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bạn muốn đi đâu?',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tìm khách sạn, điểm đến, ngày lưu trú...',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => context.push('/filter'),
                tooltip: 'Lọc phòng trống',
                icon: const Icon(
                  Icons.tune_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryList() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: types.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final bool isSelected = index == typeAccommodationSelect;
          return Material(
            color: isSelected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () {
                setState(() {
                  typeAccommodationSelect = index;
                  _refreshAccommodationData(locationId);
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      types[index]['icon'] as IconData,
                      color: isSelected ? Colors.white : AppColors.primary,
                      size: 18,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      types[index]['label'] as String,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle({
    required String title,
    String? actionLabel,
    VoidCallback? onTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        if (onTap != null && actionLabel != null)
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(0, 32),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionLabel,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildNearbyList() {
    return SizedBox(
      height: 292,
      child: FutureBuilder<ApiResponse<List<AccommodationSummary>>>(
        future: _nearbyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final bool isError = snapshot.hasError;
          final data = snapshot.data?.data ?? [];

          if (isError || data.isEmpty) {
            return _buildEmptyBox(
              icon: isError
                  ? Icons.wifi_off_rounded
                  : Icons.hotel_class_outlined,
              message: isError
                  ? 'Không thể kết nối máy chủ.'
                  : 'Chưa có chỗ nghỉ phù hợp trong khu vực này.',
              onRetry: isError ? _initData : null,
            );
          }

          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: data.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) => _createNearbyCard(data[index]),
          );
        },
      ),
    );
  }

  Widget _buildPopularList() {
    return FutureBuilder<ApiResponse<List<AccommodationSummary>>>(
      future: _popularFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        final bool isError = snapshot.hasError;
        final data = snapshot.data?.data ?? [];

        if (isError || data.isEmpty) {
          return _buildEmptyBox(
            icon: isError
                ? Icons.error_outline_rounded
                : Icons.star_border_rounded,
            message: isError
                ? 'Không thể tải danh sách chỗ nghỉ nổi bật.'
                : 'Chưa có chỗ nghỉ nổi bật nào cho danh mục này.',
            onRetry: isError ? _initData : null,
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: data.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) => _createPopularCard(data[index]),
        );
      },
    );
  }

  Widget _buildEmptyBox({
    required IconData icon,
    required String message,
    VoidCallback? onRetry,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: AppColors.textMuted),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Thử lại'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _createNearbyCard(AccommodationSummary item) {
    final double rating = item.averageRating ?? 0.0;

    return GestureDetector(
      onTap: () => context.push('/accommodation/${item.accommodationId}'),
      child: Container(
        width: 264,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(17),
                  ),
                  child: Image.network(
                    MediaUrlResolver.resolve(item.image),
                    height: 152,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 152,
                      color: AppColors.surfaceMuted,
                      child: const Center(
                        child: Icon(
                          Icons.hotel_outlined,
                          size: 40,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
                if (item.hasDiscount)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.getDiscountLabel(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ),
                if (rating > 0)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppColors.accent,
                            size: 14,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            rating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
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
                    Text(
                      item.accommodationName ?? 'Chưa có tên',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                            item.address ?? 'Chưa cập nhật địa chỉ',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    if (item.hasDiscount)
                      Text(
                        '${item.getOriginalPriceToString()} đ',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    RichText(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '${item.getFinalPriceToString()} đ',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 16.5,
                            ),
                          ),
                          const TextSpan(
                            text: ' / đêm',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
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

  Widget _createPopularCard(AccommodationSummary item) {
    final double rating = item.averageRating ?? 0.0;

    return GestureDetector(
      onTap: () => context.push('/accommodation/${item.accommodationId}'),
      child: Container(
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
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    MediaUrlResolver.resolve(item.image),
                    width: 102,
                    height: 102,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 102,
                      height: 102,
                      color: AppColors.surfaceMuted,
                      child: const Icon(
                        Icons.hotel_outlined,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
                if (item.hasDiscount)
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
                        item.getDiscountLabel(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 10.5,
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
                          item.accommodationName ?? 'Chưa có tên',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (rating > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.starSoft,
                            borderRadius: BorderRadius.circular(10),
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
                                rating.toStringAsFixed(1),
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
                          item.address ?? 'Chưa cập nhật địa chỉ',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (item.hasDiscount)
                    Text(
                      '${item.getOriginalPriceToString()} đ',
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
                          text: '${item.getFinalPriceToString()} đ',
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
