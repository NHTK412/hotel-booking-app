class LocationResponse {
  int? locationId;
  String? districtName;
  String? provinceName;
  double? latitude;
  double? longitude;

  LocationResponse({
    this.districtName,
    this.provinceName,
    this.locationId,
    this.latitude,
    this.longitude,
  });

  factory LocationResponse.fromJson(Map<String, dynamic> json) {
    return LocationResponse(
      locationId: json['locationId'] as int?,
      districtName: json['districtName'] as String?,
      provinceName: json['provinceName'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }
}
