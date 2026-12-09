import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/di/service_locator.dart';
import 'package:hotel_booking_app/core/models/json_parsers.dart';
import 'package:hotel_booking_app/features/notification/data/notification_repository.dart';

class NotificationItemModel {
  final int notificationId;
  final String type;
  final String title;
  final String body;
  final String? referenceType;
  final int? referenceId;
  final bool isRead;
  final DateTime? createdAt;

  const NotificationItemModel({
    required this.notificationId,
    required this.type,
    required this.title,
    required this.body,
    this.referenceType,
    this.referenceId,
    required this.isRead,
    this.createdAt,
  });

  factory NotificationItemModel.fromJson(Map<String, dynamic> json) {
    return NotificationItemModel(
      notificationId: safeAsInt(json['notificationId']),
      type: safeAsString(json['type'], fallback: 'SYSTEM'),
      title: safeAsString(json['title']),
      body: safeAsString(json['body']),
      referenceType: json['referenceType']?.toString(),
      referenceId: json['referenceId'] != null ? safeAsInt(json['referenceId']) : null,
      isRead: safeAsBool(json['isRead']),
      createdAt: safeAsDateTime(json['createdAt']),
    );
  }
}

class NotificationCenterScreen extends StatefulWidget {
  const NotificationCenterScreen({super.key});

  @override
  State<NotificationCenterScreen> createState() => _NotificationCenterScreenState();
}

class _NotificationCenterScreenState extends State<NotificationCenterScreen> {
  late final NotificationRepository _repo;
  List<NotificationItemModel> _items = [];
  bool _loading = true;
  bool _onlyUnread = false;

  @override
  void initState() {
    super.initState();
    _repo = NotificationRepository(getIt<Dio>());
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _loading = true);
    try {
      final res = await _repo.listNotifications(
        isRead: _onlyUnread ? false : null,
        page: 0,
        size: 30,
      );
      final data = res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
      final page = PagedResponse.fromJson(data, NotificationItemModel.fromJson);
      if (!mounted) return;
      setState(() {
        _items = page.content;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      await _repo.markAllAsRead();
      if (!mounted) return;
      await _loadNotifications();
    } catch (_) {}
  }

  Future<void> _handleTap(NotificationItemModel item) async {
    if (!item.isRead) {
      try {
        await _repo.markAsRead(item.notificationId);
      } catch (_) {}
    }
    if (!mounted) return;
    if (item.referenceType == 'BOOKING') {
      context.push('/calendar_detail');
    } else {
      _loadNotifications();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hộp thư Thông báo'),
        actions: [
          IconButton(
            tooltip: _onlyUnread ? 'Xem tất cả' : 'Chỉ xem chưa đọc',
            icon: Icon(_onlyUnread ? Icons.filter_alt : Icons.filter_alt_outlined),
            onPressed: () {
              setState(() => _onlyUnread = !_onlyUnread);
              _loadNotifications();
            },
          ),
          IconButton(
            tooltip: 'Đánh dấu tất cả đã đọc',
            icon: const Icon(Icons.done_all),
            onPressed: _markAllAsRead,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 120),
                      Center(child: Text('Chưa có thông báo nào.')),
                    ],
                  )
                : ListView.separated(
                    itemCount: _items.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      return ListTile(
                        tileColor: item.isRead
                            ? AppColors.surface
                            : AppColors.primarySoft,
                        leading: Icon(
                          item.isRead
                              ? Icons.notifications_none_rounded
                              : Icons.notifications_active_rounded,
                          color: item.isRead
                              ? AppColors.textMuted
                              : AppColors.primary,
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontWeight: item.isRead ? FontWeight.normal : FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(item.body),
                        onTap: () => _handleTap(item),
                      );
                    },
                  ),
      ),
    );
  }
}
