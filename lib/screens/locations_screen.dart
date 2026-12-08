import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/network/app_client.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/model/location/location_response.dart';
import 'package:hotel_booking_app/data/repositories/location_repository.dart';
import 'package:hotel_booking_app/data/service/location_service.dart';
import 'package:hotel_booking_app/data/service/location_servider.dart';

class LocationsScreen extends StatefulWidget {
  const LocationsScreen({super.key});

  @override
  State<LocationsScreen> createState() => _LocationsScreenState();
}

class _LocationsScreenState extends State<LocationsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final LocationRepository _locationRepository = LocationRepository(
    LocationService(),
  );

  List<LocationResponse> _allLocations = [];
  List<LocationResponse> _filteredLocations = [];
  Timer? _debounce;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadInitialLocations();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialLocations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final response = await _locationRepository.getAllLocations();
      final data = response.data ?? [];
      if (!mounted) return;
      setState(() {
        _allLocations = data;
        _filteredLocations = data;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _normalizeVietnamese(String input) {
    const withDiacritics =
        'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
    const withoutDiacritics =
        'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';
    String result = input.toLowerCase().trim();
    for (int i = 0; i < withDiacritics.length; i++) {
      result = result.replaceAll(withDiacritics[i], withoutDiacritics[i]);
    }
    return result;
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();

    if (_allLocations.isNotEmpty) {
      if (trimmed.isEmpty) {
        setState(() {
          _filteredLocations = _allLocations;
          _errorMessage = '';
        });
        return;
      }

      final normalizedQuery = _normalizeVietnamese(trimmed);
      final matched = _allLocations.where((item) {
        final combined = '${item.districtName ?? ''} ${item.provinceName ?? ''}';
        return _normalizeVietnamese(combined).contains(normalizedQuery);
      }).toList();

      setState(() {
        _filteredLocations = matched;
        _errorMessage = '';
      });
      return;
    }

    // Fallback gọi API tìm kiếm nếu chưa tải được danh sách tổng
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (trimmed.isNotEmpty) {
        _fetchLocationsFromApi(trimmed);
      }
    });
  }

  Future<void> _fetchLocationsFromApi(String keyword) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final ApiResponse<List<LocationResponse>> response =
          await _locationRepository.getLocations(keyword: trimmed, size: 30);

      if (!mounted) return;
      setState(() {
        _filteredLocations = response.data ?? [];
        _errorMessage = _filteredLocations.isEmpty
            ? 'Không tìm thấy địa điểm phù hợp.'
            : '';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Không thể tải danh sách địa điểm. Vui lòng thử lại.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String? _toNullIfBlank(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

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
      String? ad = _toNullIfBlank(
        place.administrativeArea == 'Bình Dương'
            ? 'Hồ Chí Minh'
            : place.administrativeArea,
      );
      if (ad != null) {
        ad = ad.replaceAll(RegExp(r'^(Tỉnh|Thành phố)\s*'), '');
      }

      final Map<String, dynamic> queryParameters = {
        'subAdministrativeArea': sub,
        'administrativeArea': ad,
        'longitude': longitude,
        'latitude': latitude,
      }..removeWhere((key, value) => value == null);

      final response = await ApiClient().dio.get(
        'locations/me',
        queryParameters: queryParameters,
      );

      final data = response.data['data'];
      if (data == null) {
        throw Exception('Không xác định được địa điểm.');
      }

      final String label = "${data['districtName']}, ${data['provinceName']}";
      if (!mounted) return;

      context.pop({'label': label, 'locationId': data['locationId']});
    } on DioException {
      if (mounted) {
        setState(() {
          _errorMessage = 'Không thể định vị vị trí hiện tại.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Vui lòng bật GPS để sử dụng vị trí hiện tại.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasQuery = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Chọn địa điểm'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: _onSearchChanged,
                onSubmitted: (value) {
                  if (_allLocations.isNotEmpty) {
                    _onSearchChanged(value);
                  } else {
                    _fetchLocationsFromApi(value);
                  }
                },
                decoration: InputDecoration(
                  hintText: 'Nhập quận/huyện, tỉnh/thành phố...',
                  fillColor: AppColors.surface,
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primary,
                  ),
                  suffixIcon: hasQuery
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isLoading ? null : _useCurrentLocation,
                  icon: const Icon(Icons.my_location_rounded, size: 18),
                  label: const Text('Sử dụng vị trí hiện tại'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.primarySoft,
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primaryBorder),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    hasQuery ? 'Kết quả tìm kiếm' : 'Danh sách địa điểm',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (_filteredLocations.isNotEmpty)
                    Text(
                      '${_filteredLocations.length} địa điểm',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (_errorMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    _errorMessage,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : _filteredLocations.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_city_rounded,
                              size: 48,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              hasQuery
                                  ? 'Không tìm thấy địa điểm khớp với "${_searchController.text.trim()}"'
                                  : 'Nhập tên quận/huyện hoặc tỉnh để tìm kiếm',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: ListView.separated(
                          itemCount: _filteredLocations.length,
                          separatorBuilder: (_, __) => const Divider(
                            height: 1,
                            color: AppColors.border,
                            indent: 56,
                          ),
                          itemBuilder: (context, index) {
                            final item = _filteredLocations[index];
                            return ListTile(
                              onTap: () => context.pop({
                                'label':
                                    '${item.districtName}, ${item.provinceName}',
                                'locationId': item.locationId ?? 1,
                              }),
                              leading: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.location_on_outlined,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                item.districtName ?? 'Khu vực',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                item.provinceName ?? '',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textMuted,
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
