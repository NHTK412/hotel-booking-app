import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/core/utils/media_url_resolver.dart';
import 'package:hotel_booking_app/data/model/accommodation/accommodation_summary.dart';
import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/model/location/location_response.dart';
import 'package:hotel_booking_app/data/repositories/accommodation_repository.dart';
import 'package:hotel_booking_app/data/repositories/location_repository.dart';
import 'package:hotel_booking_app/data/service/accommodation_service.dart';
import 'package:hotel_booking_app/data/service/location_service.dart';
import 'package:hotel_booking_app/data/service/location_servider.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:url_launcher/url_launcher.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const LatLng _defaultCenter = LatLng(10.7769, 106.7009);
  static const double _defaultZoom = 13.0;
  static const Color _primaryColor = AppColors.primary;

  late final AccommodationRepository _accommodationRepository;
  late final LocationRepository _locationRepository;
  final MapController _mapController = MapController();

  bool _isLoading = true;
  bool _isNearbyMode = true;
  bool _showSearchAreaButton = false;
  bool _mapReady = false;

  LatLng? _userLocation;
  LatLng _currentMapCenter = _defaultCenter;

  List<AccommodationSummary> _accommodations = [];
  int? _selectedAccommodationId;

  List<String> _provinces = [];
  List<LocationResponse> _districts = [];
  String? _selectedProvince;
  LocationResponse? _selectedDistrict;

  String? _statusBanner;

  @override
  void initState() {
    super.initState();
    _accommodationRepository = AccommodationRepository(AccommodationService());
    _locationRepository = LocationRepository(LocationService());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initMapData();
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _initMapData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _statusBanner = null;
    });

    await Future.wait([
      _loadProvinces(),
      _loadUserLocation(),
    ]);

    await _searchNearbyWithSmartFallback(
      target: _userLocation,
      useGpsContext: true,
    );
  }

  Future<void> _loadProvinces() async {
    try {
      final response = await _locationRepository.getProvinces();
      if (mounted && response.data != null) {
        setState(() {
          _provinces = response.data!;
        });
      }
    } catch (_) {
      // Danh sách tỉnh sẽ được tải lại nếu người dùng bấm mở bộ chọn
    }
  }

  Future<void> _loadUserLocation() async {
    try {
      final Position position = await LocationServider.getCurrentLocation();
      if (mounted) {
        _userLocation = LatLng(position.latitude, position.longitude);
        _currentMapCenter = _userLocation!;
      }
    } catch (_) {
      // Nếu thiết bị tắt GPS hoặc từ chối quyền, tiếp tục dùng fallback
    }
  }

  Future<void> _searchNearbyWithSmartFallback({
    LatLng? target,
    required bool useGpsContext,
  }) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _showSearchAreaButton = false;
      _selectedAccommodationId = null;
      if (useGpsContext) {
        _isNearbyMode = true;
        _selectedProvince = null;
        _selectedDistrict = null;
        _districts = [];
      }
    });

    try {
      List<AccommodationSummary> results = [];
      String? banner;

      if (target != null) {
        // Bước 1: Tìm bán kính gần (~5km - precision 5)
        final res5 = await _accommodationRepository.getAllAccommodationsByNearby(
          target.latitude,
          target.longitude,
          5,
        );
        results = _filterValidCoordinates(res5.data ?? []);

        // Bước 2: Nếu rỗng, tự nới rộng sang ~25km (precision 4)
        if (results.isEmpty) {
          final res4 = await _accommodationRepository
              .getAllAccommodationsByNearby(
                target.latitude,
                target.longitude,
                4,
              );
          results = _filterValidCoordinates(res4.data ?? []);
          if (results.isNotEmpty) {
            banner = useGpsContext
                ? 'Không có chỗ nghỉ trong 5km — đang hiển thị khu vực lân cận (${results.length}).'
                : 'Đang hiển thị ${results.length} chỗ nghỉ quanh khu vực này.';
          }
        }

        // Bước 3: Nếu vẫn rỗng và đang ở chế độ "Gần tôi", tự fallback sang toàn tỉnh hiện tại
        if (results.isEmpty && useGpsContext) {
          try {
            final currentLocRes = await _locationRepository.getCurrentLocation(
              latitude: target.latitude,
              longitude: target.longitude,
            );
            final provinceName = currentLocRes.data?.provinceName;
            if (provinceName != null && provinceName.trim().isNotEmpty) {
              final provinceRes = await _accommodationRepository
                  .getAllAccommodations(
                    page: 0,
                    size: 50,
                    province: provinceName,
                  );
              results = _filterValidCoordinates(provinceRes.data ?? []);
              if (results.isNotEmpty) {
                banner =
                    'Không có chỗ nghỉ gần bạn — đang hiển thị ${results.length} chỗ nghỉ tại $provinceName.';
              }
            }
          } catch (_) {
            // Bỏ qua nếu không ánh xạ được tỉnh từ tọa độ
          }
        }
      }

      // Bước 4: Fallback cuối cùng nếu vẫn rỗng (hiển thị chỗ nghỉ nổi bật toàn quốc)
      if (results.isEmpty && useGpsContext) {
        final fallbackRes = await _accommodationRepository.getAllAccommodations(
          page: 0,
          size: 30,
          sortBy: true,
        );
        results = _filterValidCoordinates(fallbackRes.data ?? []);
        if (results.isNotEmpty) {
          banner =
              'Chưa có chỗ nghỉ gần vị trí hiện tại — đang hiển thị ${results.length} chỗ nghỉ nổi bật.';
        } else {
          banner = 'Chưa có chỗ nghỉ nào có tọa độ trên bản đồ.';
        }
      } else if (results.isEmpty && !useGpsContext) {
        banner = 'Không tìm thấy chỗ nghỉ nào trong khu vực bản đồ này.';
      }

      if (!mounted) return;
      setState(() {
        _accommodations = results;
        _statusBanner = banner;
        _isLoading = false;
      });

      if (results.isNotEmpty) {
        _fitCameraToAccommodations(results);
      } else if (target != null) {
        _moveCameraSafely(target, 12.5);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _statusBanner = 'Không thể tải dữ liệu bản đồ. Vui lòng thử lại.';
      });
    }
  }

  Future<void> _selectProvince(String province) async {
    if (!mounted) return;
    setState(() {
      _isNearbyMode = false;
      _selectedProvince = province;
      _selectedDistrict = null;
      _districts = [];
      _isLoading = true;
      _showSearchAreaButton = false;
      _selectedAccommodationId = null;
      _statusBanner = null;
    });

    try {
      final resultsFuture = _accommodationRepository.getAllAccommodations(
        page: 0,
        size: 50,
        province: province,
      );
      final districtsFuture = _locationRepository.getDistrictsByProvince(
        province,
      );

      final ApiResponse<List<AccommodationSummary>> accRes =
          await resultsFuture;
      List<LocationResponse> loadedDistricts = [];
      try {
        final distRes = await districtsFuture;
        loadedDistricts = distRes.data ?? [];
      } catch (_) {}

      final validList = _filterValidCoordinates(accRes.data ?? []);

      if (!mounted) return;
      setState(() {
        _districts = loadedDistricts;
        _accommodations = validList;
        _isLoading = false;
        _statusBanner = validList.isEmpty
            ? 'Chưa có chỗ nghỉ nào tại $province.'
            : 'Tìm thấy ${validList.length} chỗ nghỉ tại $province.';
      });

      if (validList.isNotEmpty) {
        _fitCameraToAccommodations(validList);
      } else {
        final firstWithCoords = loadedDistricts.where(
          (d) => d.latitude != null && d.longitude != null && d.latitude != 0,
        );
        if (firstWithCoords.isNotEmpty) {
          final target = firstWithCoords.first;
          _moveCameraSafely(LatLng(target.latitude!, target.longitude!), 11.5);
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _statusBanner = 'Không thể tải danh sách chỗ nghỉ tại $province.';
      });
    }
  }

  Future<void> _selectDistrict(LocationResponse? district) async {
    if (_selectedProvince == null) return;
    if (district == null) {
      await _selectProvince(_selectedProvince!);
      return;
    }

    setState(() {
      _selectedDistrict = district;
      _isLoading = true;
      _showSearchAreaButton = false;
      _selectedAccommodationId = null;
      _statusBanner = null;
    });

    try {
      final accRes = await _accommodationRepository.getAllAccommodations(
        page: 0,
        size: 50,
        locationId: district.locationId,
      );
      final validList = _filterValidCoordinates(accRes.data ?? []);
      final label = district.districtName ?? _selectedProvince!;

      if (!mounted) return;
      setState(() {
        _accommodations = validList;
        _isLoading = false;
        _statusBanner = validList.isEmpty
            ? 'Chưa có chỗ nghỉ nào tại $label.'
            : 'Tìm thấy ${validList.length} chỗ nghỉ tại $label.';
      });

      if (validList.isNotEmpty) {
        _fitCameraToAccommodations(validList);
      } else if (district.latitude != null &&
          district.longitude != null &&
          district.latitude != 0) {
        _moveCameraSafely(
          LatLng(district.latitude!, district.longitude!),
          13.0,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _statusBanner = 'Không thể tải danh sách chỗ nghỉ theo quận/huyện.';
      });
    }
  }

  List<AccommodationSummary> _filterValidCoordinates(
    List<AccommodationSummary> items,
  ) {
    return items
        .where(
          (i) =>
              i.lat != null &&
              i.lng != null &&
              i.lat != 0 &&
              i.lng != 0 &&
              i.lat!.abs() <= 90 &&
              i.lng!.abs() <= 180,
        )
        .toList();
  }

  void _moveCameraSafely(LatLng center, double zoom) {
    if (!_mapReady) return;
    _mapController.move(center, zoom);
    _currentMapCenter = center;
  }

  void _fitCameraToAccommodations(List<AccommodationSummary> list) {
    if (!_mapReady || list.isEmpty) return;

    if (list.length == 1) {
      final item = list.first;
      _moveCameraSafely(LatLng(item.lat!, item.lng!), 15.0);
      return;
    }

    final points = list.map((e) => LatLng(e.lat!, e.lng!)).toList();
    final bounds = LatLngBounds.fromPoints(points);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(48, 140, 48, 80),
        maxZoom: 15.0,
      ),
    );
  }

  String _formatShortPrice(AccommodationSummary item) {
    final price = item.getFinalPrice();
    if (price <= 0) return 'Xem giá';
    if (price >= 1000000) {
      final millions = price / 1000000;
      final formatted = millions == millions.roundToDouble()
          ? millions.toInt().toString()
          : millions.toStringAsFixed(1).replaceAll('.', ',');
      return '${formatted}tr';
    }
    if (price >= 1000) {
      return '${(price / 1000).round()}k';
    }
    return '${price.round()}đ';
  }

  String _getValidImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) return '';
    if (imagePath.startsWith('http')) return imagePath;
    return MediaUrlResolver.resolve(imagePath);
  }

  Future<void> _openProvincePicker() async {
    if (_provinces.isEmpty) {
      await _loadProvinces();
    }
    if (!mounted) return;

    String query = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = _provinces
                .where(
                  (p) => p.toLowerCase().contains(query.trim().toLowerCase()),
                )
                .toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.9,
              expand: false,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const Text(
                        'Chọn Tỉnh / Thành phố',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'Tìm tỉnh, thành phố (VD: Đà Nẵng, Hà Nội)...',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        onChanged: (value) {
                          setModalState(() => query = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(
                                child: Text(
                                  'Không tìm thấy tỉnh/thành phù hợp.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              )
                            : ListView.separated(
                                controller: scrollController,
                                itemCount: filtered.length,
                                separatorBuilder: (_, __) =>
                                    Divider(height: 1, color: Colors.grey[200]),
                                itemBuilder: (context, index) {
                                  final province = filtered[index];
                                  final isSelected =
                                      province == _selectedProvince;
                                  return ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 2,
                                    ),
                                    leading: Icon(
                                      Icons.location_city_rounded,
                                      color: isSelected
                                          ? _primaryColor
                                          : Colors.grey[600],
                                    ),
                                    title: Text(
                                      province,
                                      style: TextStyle(
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isSelected
                                            ? _primaryColor
                                            : Colors.black87,
                                      ),
                                    ),
                                    trailing: isSelected
                                        ? const Icon(
                                            Icons.check_circle,
                                            color: _primaryColor,
                                          )
                                        : null,
                                    onTap: () {
                                      Navigator.pop(sheetContext);
                                      _selectProvince(province);
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _openDistrictPicker() async {
    if (_selectedProvince == null || _districts.isEmpty) return;

    String query = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = _districts.where((d) {
              final name = d.districtName ?? '';
              return name.toLowerCase().contains(query.trim().toLowerCase());
            }).toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.65,
              minChildSize: 0.4,
              maxChildSize: 0.85,
              expand: false,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      Text(
                        'Quận / Huyện tại $_selectedProvince',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'Tìm quận, huyện...',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        onChanged: (value) {
                          setModalState(() => query = value);
                        },
                      ),
                      const SizedBox(height: 8),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        leading: Icon(
                          Icons.public,
                          color: _selectedDistrict == null
                              ? _primaryColor
                              : Colors.grey[600],
                        ),
                        title: Text(
                          'Tất cả quận/huyện',
                          style: TextStyle(
                            fontWeight: _selectedDistrict == null
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: _selectedDistrict == null
                                ? _primaryColor
                                : Colors.black87,
                          ),
                        ),
                        trailing: _selectedDistrict == null
                            ? const Icon(
                                Icons.check_circle,
                                color: _primaryColor,
                              )
                            : null,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _selectDistrict(null);
                        },
                      ),
                      Divider(height: 1, color: Colors.grey[200]),
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: Colors.grey[200]),
                          itemBuilder: (context, index) {
                            final district = filtered[index];
                            final isSelected =
                                district.locationId ==
                                _selectedDistrict?.locationId;
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              leading: Icon(
                                Icons.place_outlined,
                                color: isSelected
                                    ? _primaryColor
                                    : Colors.grey[600],
                              ),
                              title: Text(
                                district.districtName ?? 'Khu vực',
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: isSelected
                                      ? _primaryColor
                                      : Colors.black87,
                                ),
                              ),
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.check_circle,
                                      color: _primaryColor,
                                    )
                                  : null,
                              onTap: () {
                                Navigator.pop(sheetContext);
                                _selectDistrict(district);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _showHotelBottomSheet(AccommodationSummary item) {
    setState(() {
      _selectedAccommodationId = item.accommodationId;
    });

    if (item.lat != null && item.lng != null) {
      _moveCameraSafely(LatLng(item.lat!, item.lng!), 15.0);
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 12,
                offset: Offset(0, -2),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: item.image != null && item.image!.isNotEmpty
                        ? Image.network(
                            _getValidImageUrl(item.image),
                            height: 190,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) =>
                                _buildPlaceholder(),
                          )
                        : _buildPlaceholder(),
                  ),
                  if (item.averageRating != null && item.averageRating! > 0)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Colors.amber,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              item.averageRating!.toStringAsFixed(1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.accommodationName ?? 'Chưa có tên',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            height: 1.25,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                item.address ?? 'Chưa cập nhật địa chỉ',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${item.getFinalPriceToString()} đ',
                        style: const TextStyle(
                          fontSize: 18,
                          color: _primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (item.hasDiscount)
                        Text(
                          '${item.getOriginalPriceToString()} đ',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      const SizedBox(height: 2),
                      Text(
                        '/đêm',
                        style: TextStyle(color: Colors.grey[500], fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openGoogleMapsDirection(item),
                      icon: const Icon(Icons.directions_outlined),
                      label: const Text('Chỉ đường'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: const BorderSide(color: _primaryColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        context.pop();
                        context.push('/accommodation/${item.accommodationId}');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Xem chi tiết',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    ).whenComplete(() {
      if (mounted) {
        setState(() => _selectedAccommodationId = null);
      }
    });
  }

  Widget _buildPlaceholder() {
    return Container(
      height: 190,
      width: double.infinity,
      color: Colors.grey[200],
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_not_supported, size: 46, color: Colors.grey),
          SizedBox(height: 8),
          Text('Chưa có hình ảnh', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Future<void> _openGoogleMapsDirection(AccommodationSummary item) async {
    if (item.lat == null || item.lng == null) return;
    final Uri uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${item.lat},${item.lng}',
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  List<Marker> _buildMarkers() {
    final List<Marker> markers = [];

    if (_userLocation != null) {
      markers.add(
        Marker(
          point: _userLocation!,
          width: 28,
          height: 28,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blueAccent.withValues(alpha: 0.22),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: Colors.blueAccent,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    for (final item in _accommodations) {
      final isSelected = item.accommodationId == _selectedAccommodationId;
      markers.add(
        Marker(
          point: LatLng(item.lat!, item.lng!),
          width: 86,
          height: 40,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () => _showHotelBottomSheet(item),
            child: AnimatedScale(
              scale: isSelected ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 160),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? _primaryColor : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? Colors.white
                            : _primaryColor.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isSelected ? 0.32 : 0.18,
                          ),
                          blurRadius: isSelected ? 8 : 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      _formatShortPrice(item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  CustomPaint(
                    size: const Size(10, 6),
                    painter: _TrianglePainter(
                      color: isSelected ? _primaryColor : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bản đồ khách sạn'),
        centerTitle: true,
        elevation: 0,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _userLocation ?? _defaultCenter,
              initialZoom: _defaultZoom,
              minZoom: 5.0,
              maxZoom: 18.0,
              onMapReady: () {
                _mapReady = true;
                if (_accommodations.isNotEmpty) {
                  _fitCameraToAccommodations(_accommodations);
                } else if (_userLocation != null) {
                  _moveCameraSafely(_userLocation!, _defaultZoom);
                }
              },
              onPositionChanged: (camera, hasGesture) {
                _currentMapCenter = camera.center;
                if (hasGesture && !_showSearchAreaButton && !_isLoading) {
                  setState(() => _showSearchAreaButton = true);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.hotel_booking_app',
                maxZoom: 19,
              ),
              MarkerLayer(markers: _buildMarkers()),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    '© OpenStreetMap',
                    onTap: () => launchUrl(
                      Uri.parse('https://www.openstreetmap.org/copyright'),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // --- THANH CHỌN ĐỊA ĐIỂM TRÊN ĐẦU BẢN ĐỒ ---
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPill(
                        icon: Icons.my_location_rounded,
                        label: 'Gần tôi',
                        selected: _isNearbyMode,
                        onTap: () async {
                          await _loadUserLocation();
                          await _searchNearbyWithSmartFallback(
                            target: _userLocation,
                            useGpsContext: true,
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        icon: Icons.location_city_rounded,
                        label: _selectedProvince ?? 'Chọn tỉnh/thành',
                        selected: !_isNearbyMode && _selectedProvince != null,
                        showDropdownIcon: true,
                        onTap: _openProvincePicker,
                      ),
                      if (_selectedProvince != null &&
                          _districts.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _FilterPill(
                          icon: Icons.place_outlined,
                          label:
                              _selectedDistrict?.districtName ??
                              'Tất cả quận/huyện',
                          selected: _selectedDistrict != null,
                          showDropdownIcon: true,
                          onTap: _openDistrictPicker,
                        ),
                      ],
                    ],
                  ),
                ),
                if (_showSearchAreaButton && !_isLoading)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Center(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          _searchNearbyWithSmartFallback(
                            target: _currentMapCenter,
                            useGpsContext: false,
                          );
                        },
                        icon: const Icon(Icons.search_rounded, size: 18),
                        label: const Text(
                          'Tìm tại khu vực này',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _primaryColor,
                          elevation: 4,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                            side: BorderSide(
                              color: _primaryColor.withValues(alpha: 0.25),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_statusBanner != null && !_isLoading)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Material(
                      elevation: 2,
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.white.withValues(alpha: 0.96),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _accommodations.isEmpty
                                  ? Icons.info_outline_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 18,
                              color: _accommodations.isEmpty
                                  ? Colors.orange[700]
                                  : _primaryColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _statusBanner!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            if (_accommodations.isEmpty)
                              TextButton(
                                onPressed: () => _searchNearbyWithSmartFallback(
                                  target: null,
                                  useGpsContext: true,
                                ),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: const Size(0, 32),
                                ),
                                child: const Text('Xem nổi bật'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // --- NÚT ĐỊNH VỊ LẠI BÊN PHẢI DƯỚI ---
          Positioned(
            right: 14,
            bottom: 36,
            child: Column(
              children: [
                if (_accommodations.isNotEmpty)
                  FloatingActionButton.small(
                    heroTag: 'fit_markers_btn',
                    backgroundColor: Colors.white,
                    foregroundColor: _primaryColor,
                    tooltip: 'Xem tất cả chỗ nghỉ',
                    onPressed: () =>
                        _fitCameraToAccommodations(_accommodations),
                    child: const Icon(Icons.zoom_out_map_rounded),
                  ),
                const SizedBox(height: 10),
                FloatingActionButton.small(
                  heroTag: 'my_location_btn',
                  backgroundColor: Colors.white,
                  foregroundColor: _primaryColor,
                  tooltip: 'Về vị trí của tôi',
                  onPressed: () async {
                    await _loadUserLocation();
                    if (_userLocation != null) {
                      _moveCameraSafely(_userLocation!, 14.0);
                    }
                  },
                  child: const Icon(Icons.gps_fixed_rounded),
                ),
              ],
            ),
          ),

          if (_isLoading)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool showDropdownIcon;
  final VoidCallback onTap;

  const _FilterPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.showDropdownIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF1E40AF);
    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(24),
      color: selected ? activeColor : Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : activeColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : Colors.black87,
                ),
              ),
              if (showDropdownIcon) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: selected ? Colors.white : Colors.grey[700],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;

  const _TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _TrianglePainter oldDelegate) =>
      oldDelegate.color != color;
}
