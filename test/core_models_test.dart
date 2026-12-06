import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_booking_app/core/models/booking_status_enum.dart';
import 'package:hotel_booking_app/core/models/json_parsers.dart';
import 'package:hotel_booking_app/core/models/payment_status_enum.dart';
import 'package:hotel_booking_app/core/utils/media_url_resolver.dart';

void main() {
  group('Null-safe Core Models & Enums (HBV2-26)', () {
    test('BookingStatusEnum parses all 7 v2.0 states and unknown fallback', () {
      expect(BookingStatusEnum.fromJson('WAITING_FOR_PAYMENT'), BookingStatusEnum.waitingForPayment);
      expect(BookingStatusEnum.fromJson('CONFIRMED'), BookingStatusEnum.confirmed);
      expect(BookingStatusEnum.fromJson('CHECKED_IN'), BookingStatusEnum.checkedIn);
      expect(BookingStatusEnum.fromJson('CHECKED_OUT'), BookingStatusEnum.checkedOut);
      expect(BookingStatusEnum.fromJson('CANCELED'), BookingStatusEnum.canceled);
      expect(BookingStatusEnum.fromJson('EXPIRED'), BookingStatusEnum.expired);
      expect(BookingStatusEnum.fromJson('NO_SHOW'), BookingStatusEnum.noShow);
      expect(BookingStatusEnum.fromJson('FUTURE_STATE'), BookingStatusEnum.unknown);
      expect(BookingStatusEnum.fromJson(null), BookingStatusEnum.unknown);
    });

    test('PaymentStatusEnum parses all 5 v2.0 states and unknown fallback', () {
      expect(PaymentStatusEnum.fromJson('PENDING'), PaymentStatusEnum.pending);
      expect(PaymentStatusEnum.fromJson('SUCCESS'), PaymentStatusEnum.success);
      expect(PaymentStatusEnum.fromJson('FAILED'), PaymentStatusEnum.failed);
      expect(PaymentStatusEnum.fromJson('REFUND_PENDING'), PaymentStatusEnum.refundPending);
      expect(PaymentStatusEnum.fromJson('REFUNDED'), PaymentStatusEnum.refunded);
      expect(PaymentStatusEnum.fromJson('NEW_STATUS'), PaymentStatusEnum.unknown);
      expect(PaymentStatusEnum.fromJson(null), PaymentStatusEnum.unknown);
    });

    test('Safe JSON parsers handle null, int, double, and string safely', () {
      expect(safeAsDouble(100), 100.0);
      expect(safeAsDouble('250.5'), 250.5);
      expect(safeAsDouble(null, fallback: 1.0), 1.0);
      expect(safeAsInt('42'), 42);
      expect(safeAsInt(null), 0);
      expect(safeAsBool('true'), true);
      expect(safeAsBool(null), false);

      final page = PagedResponse<String>.fromJson(null, (m) => m.toString());
      expect(page.content, isEmpty);
      expect(page.last, isTrue);

      final err = ApiError.fromJson({'status': 409, 'errorCode': 'VOUCHER_EXHAUSTED', 'message': 'Hết lượt'});
      expect(err.status, 409);
      expect(err.errorCode, 'VOUCHER_EXHAUSTED');

      expect(MediaUrlResolver.resolve('https://minio.local/hotel-avatars/a.png'),
          'https://minio.local/hotel-avatars/a.png');
      expect(MediaUrlResolver.resolve(null), '');
      expect(MediaUrlResolver.isSuccessStatusCode(201), isTrue);
      expect(MediaUrlResolver.isSuccessStatusCode(404), isFalse);
    });
  });
}
