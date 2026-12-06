import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_booking_app/features/auth/presentation/splash_screen.dart';
import 'package:hotel_booking_app/features/notification/presentation/notification_center_screen.dart';

void main() {
  group('Flutter Widget & Feature Model Tests (HBV2-35)', () {
    testWidgets('SplashScreen renders loading indicator and hotel icon cleanly', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byIcon(Icons.hotel_class_rounded), findsOneWidget);
    });

    test('NotificationItemModel.fromJson parses full and partial payloads safely', () {
      final full = NotificationItemModel.fromJson({
        'notificationId': 42,
        'type': 'BOOKING_CONFIRMED',
        'title': 'Thanh toán thành công',
        'body': 'Đơn #100 đã xác nhận',
        'referenceType': 'BOOKING',
        'referenceId': 100,
        'isRead': false,
        'createdAt': '2026-12-06T10:00:00',
      });
      expect(full.notificationId, 42);
      expect(full.type, 'BOOKING_CONFIRMED');
      expect(full.isRead, isFalse);
      expect(full.referenceId, 100);
      expect(full.createdAt, isNotNull);

      final partial = NotificationItemModel.fromJson({});
      expect(partial.notificationId, 0);
      expect(partial.type, 'SYSTEM');
      expect(partial.isRead, isFalse);
    });
  });
}
