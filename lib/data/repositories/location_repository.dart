import 'package:dio/dio.dart';
import 'package:hotel_booking_app/data/model/api_response.dart';
import 'package:hotel_booking_app/data/model/location/location_response.dart';
import 'package:hotel_booking_app/data/service/location_service.dart';

class LocationRepository {
  final LocationService locationService;

  LocationRepository(this.locationService);

  Future<ApiResponse<List<LocationResponse>>> getLocations({
    required String keyword,
    int page = 0,
    int size = 10,
  }) async {
    try {
      final Response response = await locationService.getLocations(
        keyword: keyword,
        page: page,
        size: size,
      );

      return ApiResponse.fromJson(
        response.statusCode,
        response.data,
        (data) => (data as List)
            .map((item) => LocationResponse.fromJson(item))
            .toList(),
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<ApiResponse<List<LocationResponse>>> getAllLocations() async {
    final Response response = await locationService.getAllLocations();
    return ApiResponse.fromJson(
      response.statusCode,
      response.data,
      (data) => (data as List)
          .map(
            (item) => LocationResponse.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Future<ApiResponse<List<String>>> getProvinces() async {
    final Response response = await locationService.getProvinces();
    return ApiResponse.fromJson(
      response.statusCode,
      response.data,
      (data) => (data as List).map((item) => item.toString()).toList(),
    );
  }

  Future<ApiResponse<List<LocationResponse>>> getDistrictsByProvince(
    String province,
  ) async {
    final Response response = await locationService.getDistrictsByProvince(
      province,
    );
    return ApiResponse.fromJson(
      response.statusCode,
      response.data,
      (data) => (data as List)
          .map(
            (item) => LocationResponse.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Future<ApiResponse<LocationResponse>> getCurrentLocation({
    required double latitude,
    required double longitude,
  }) async {
    final Response response = await locationService.getCurrentLocation(
      latitude: latitude,
      longitude: longitude,
    );
    return ApiResponse.fromJson(
      response.statusCode,
      response.data,
      (data) => LocationResponse.fromJson(data as Map<String, dynamic>),
    );
  }
}
