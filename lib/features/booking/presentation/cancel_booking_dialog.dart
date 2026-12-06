import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:hotel_booking_app/core/di/service_locator.dart';
import 'package:hotel_booking_app/core/models/json_parsers.dart';

class CancelBookingDialog extends StatefulWidget {
  final int bookingId;
  final VoidCallback onCanceled;

  const CancelBookingDialog({
    super.key,
    required this.bookingId,
    required this.onCanceled,
  });

  @override
  State<CancelBookingDialog> createState() => _CancelBookingDialogState();
}

class _CancelBookingDialogState extends State<CancelBookingDialog> {
  final TextEditingController _reasonController = TextEditingController();
  bool _loadingPreview = true;
  bool _submitting = false;
  bool _confirmZeroRefund = false;
  int _refundPercent = 0;
  double _refundAmount = 0;
  bool _requiresZeroConfirm = false;
  String _policyDescription = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _loadPreview() async {
    try {
      final res = await getIt<Dio>().get('bookings/${widget.bookingId}/cancel-preview');
      final data = res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
      if (!mounted) return;
      if (data != null) {
        setState(() {
          _refundPercent = safeAsInt(data['refundPercent']);
          _refundAmount = safeAsDouble(data['refundAmount']);
          _requiresZeroConfirm = safeAsBool(data['requiresZeroRefundConfirmation']);
          _policyDescription = safeAsString(data['policyDescription']);
          _loadingPreview = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingPreview = false;
        _error = 'Không thể tải thông tin chính sách hoàn tiền.';
      });
    }
  }

  Future<void> _submitCancel() async {
    if (_requiresZeroConfirm && !_confirmZeroRefund) {
      return;
    }
    setState(() => _submitting = true);
    try {
      await getIt<Dio>().patch(
        'bookings/${widget.bookingId}/cancel',
        data: {
          'reason': _reasonController.text.trim(),
          'confirmZeroRefund': _confirmZeroRefund,
        },
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      widget.onCanceled();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Hủy đơn thất bại. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Hủy đơn đặt phòng #${widget.bookingId}'),
      content: _loadingPreview
          ? const SizedBox(height: 80, child: Center(child: CircularProgressIndicator()))
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_error != null)
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  Text('Tỷ lệ hoàn tiền: $_refundPercent%',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('Số tiền dự kiến hoàn: ${_refundAmount.toStringAsFixed(0)} VND'),
                  if (_policyDescription.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(_policyDescription, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _reasonController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Lý do hủy phòng (tùy chọn)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (_requiresZeroConfirm) ...[
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _confirmZeroRefund,
                      onChanged: (v) => setState(() => _confirmZeroRefund = v ?? false),
                      title: const Text(
                        'Tôi đồng ý hủy phòng với mức hoàn tiền 0% (< 24 giờ trước check-in).',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Đóng'),
        ),
        FilledButton(
          onPressed: (_loadingPreview || _submitting || (_requiresZeroConfirm && !_confirmZeroRefund))
              ? null
              : _submitCancel,
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Xác nhận hủy'),
        ),
      ],
    );
  }
}
