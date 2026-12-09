import 'package:dio/dio.dart';
import 'package:hotel_booking_app/core/network/app_client.dart';

class LocationService {
  final Dio dio = ApiClient().dio;

  Future<Response> getLocations({
    required String keyword,
    int page = 0,
    int size = 10,
  }) async {
    try {
      Map<String, dynamic> queryParameters = {
        'keyword': keyword,
        'page': page,
        'size': size,
      };
      final response = await dio.get(
        'locations/search',
        queryParameters: queryParameters,
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getAllLocations() async {
    return dio.get('locations/all');
  }

  Future<Response> getProvinces() async {
    return dio.get('locations/provinces');
  }

  Future<Response> getDistrictsByProvince(String province) async {
    return dio.get(
      'locations/districts',
      queryParameters: {'province': province},
    );
  }

  Future<Response> getCurrentLocation({
    required double latitude,
    required double longitude,
  }) async {
    return dio.get(
      'locations/me',
      queryParameters: {
        'latitude': latitude,
        'longitude': longitude,
      },
    );
  }
}
