import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_booking_app/features/auth/providers/auth_providers.dart';

class NotificationRepository {
  final Dio _dio;
  NotificationRepository(this._dio);

  Future<Response<dynamic>> listNotifications({
    bool? isRead,
    int page = 0,
    int size = 20,
  }) {
    return _dio.get(
      'notifications',
      queryParameters: {
        if (isRead != null) 'isRead': isRead,
        'page': page,
        'size': size,
      },
    );
  }

  Future<Response<dynamic>> getUnreadCount() =>
      _dio.get('notifications/unread-count');

  Future<Response<dynamic>> markAsRead(int notificationId) =>
      _dio.patch('notifications/$notificationId/read');

  Future<Response<dynamic>> markAllAsRead() =>
      _dio.patch('notifications/read-all');
}

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(dioProvider)),
);
