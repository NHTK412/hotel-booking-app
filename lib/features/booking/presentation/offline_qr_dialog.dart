import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:hotel_booking_app/core/di/service_locator.dart';
import 'package:qr_flutter/qr_flutter.dart';

class OfflineQrDialog extends StatefulWidget {
  final int bookingId;
  final String? initialToken;

  const OfflineQrDialog({
    super.key,
    required this.bookingId,
    this.initialToken,
  });

  @override
  State<OfflineQrDialog> createState() => _OfflineQrDialogState();
}

class _OfflineQrDialogState extends State<OfflineQrDialog> {
  String? _token;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialToken != null && widget.initialToken!.isNotEmpty) {
      _token = widget.initialToken;
    } else {
      _fetchQrToken();
    }
  }

  Future<void> _fetchQrToken() async {
    setState(() => _loading = true);
    try {
      final res = await getIt<Dio>().get('bookings/${widget.bookingId}/qr-token');
      final data = res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
      if (!mounted) return;
      setState(() {
        _token = data?['checkInQrToken']?.toString();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Chỉ cấp mã QR Check-in cho đơn đã xác nhận thanh toán.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Mã QR Check-in #${widget.bookingId}'),
      content: SizedBox(
        width: 240,
        child: _loading
            ? const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
            : _error != null
                ? Text(_error!, textAlign: TextAlign.center)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_token != null && _token!.isNotEmpty)
                        QrImageView(
                          data: _token!,
                          version: QrVersions.auto,
                          size: 200,
                          backgroundColor: Colors.white,
                        ),
                      const SizedBox(height: 10),
                      const Text(
                        'Xuất trình mã này cho Lễ tân khi nhận phòng.\nKý số HMAC-SHA256 · Hiệu lực 24 giờ.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đóng'),
        ),
      ],
    );
  }
}
