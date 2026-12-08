import 'package:hotel_booking_app/data/enum/booking_status_enum.dart';

class BookingSummary {
  final int bookingId;
  final String customerEmail;
  final String customerName;
  final String customerPhone;
  final double finalPrice;
  final BookingStatusEnum status;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final int? accommodationId;
  final String? accommodationName;
  final String? roomTypeName;
  final String? roomNumber;

  BookingSummary({
    required this.bookingId,
    required this.customerEmail,
    required this.customerName,
    required this.customerPhone,
    required this.finalPrice,
    required this.status,
    this.checkInAt,
    this.checkOutAt,
    this.accommodationId,
    this.accommodationName,
    this.roomTypeName,
    this.roomNumber,
  });

  factory BookingSummary.fromJson(Map<String, dynamic> json) {
    return BookingSummary(
      bookingId: (json['bookingId'] as num?)?.toInt() ?? 0,
      customerEmail: (json['customerEmail'] ?? '').toString(),
      customerName: (json['customerName'] ?? '').toString(),
      customerPhone: (json['customerPhone'] ?? '').toString(),
      finalPrice: (json['finalPrice'] as num?)?.toDouble() ?? 0,
      status: BookingStatusEnum.fromJson(json['status']?.toString()),
      checkInAt: json['checkInAt'] != null
          ? DateTime.tryParse(json['checkInAt'].toString())
          : null,
      checkOutAt: json['checkOutAt'] != null
          ? DateTime.tryParse(json['checkOutAt'].toString())
          : null,
      accommodationId: (json['accommodationId'] as num?)?.toInt(),
      accommodationName: json['accommodationName']?.toString(),
      roomTypeName: json['roomTypeName']?.toString(),
      roomNumber: json['roomNumber']?.toString(),
    );
  }
}
