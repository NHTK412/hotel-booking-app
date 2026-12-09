import 'package:flutter/material.dart';

enum BookingStatusEnum {
  // chờ thanh toán (giữ phòng tối đa 15 phút)
  waitingForPayment("Chờ thanh toán", Colors.amber),
  // đã thanh toán & chờ nhận phòng (v2.0: CONFIRMED)
  confirmed("Chờ nhận phòng", Colors.orange),
  // đã nhận phòng
  checkIn("Đã nhận phòng", Colors.green),
  // đã trả phòng
  checkedOut("Đã trả phòng", Colors.blue),
  // đã hủy
  canceled("Đã hủy", Colors.red),
  // hết hạn giữ chỗ chưa thanh toán
  expired("Hết hạn", Colors.grey),
  // khách không đến nhận phòng
  noShow("Không đến nhận phòng", Colors.deepOrange);

  final String value;
  final Color color;

  const BookingStatusEnum(this.value, this.color);

  static BookingStatusEnum fromJson(String? status) {
    switch (status?.trim().toUpperCase()) {
      case 'WAITING_FOR_PAYMENT':
        return BookingStatusEnum.waitingForPayment;
      case 'CONFIRMED':
      case 'PENDING':
        return BookingStatusEnum.confirmed;
      case 'CHECKED_IN':
        return BookingStatusEnum.checkIn;
      case 'CHECKED_OUT':
        return BookingStatusEnum.checkedOut;
      case 'CANCELED':
      case 'CANCELLED':
        return BookingStatusEnum.canceled;
      case 'EXPIRED':
        return BookingStatusEnum.expired;
      case 'NO_SHOW':
        return BookingStatusEnum.noShow;
      default:
        return BookingStatusEnum.canceled;
    }
  }

  @override
  String toString() {
    return value;
  }

  // toJson (khớp 100% BookingStatusEnum v2.0 của Backend)
  String toJson() {
    return switch (this) {
      BookingStatusEnum.waitingForPayment => 'WAITING_FOR_PAYMENT',
      BookingStatusEnum.confirmed => 'CONFIRMED',
      BookingStatusEnum.checkIn => 'CHECKED_IN',
      BookingStatusEnum.checkedOut => 'CHECKED_OUT',
      BookingStatusEnum.canceled => 'CANCELED',
      BookingStatusEnum.expired => 'EXPIRED',
      BookingStatusEnum.noShow => 'NO_SHOW',
    };
  }
}
