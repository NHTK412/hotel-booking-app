import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:hotel_booking_app/core/di/service_locator.dart';
import 'package:hotel_booking_app/core/models/json_parsers.dart';
import 'package:hotel_booking_app/features/voucher/data/voucher_repository.dart';

class VoucherApplyResult {
  final String code;
  final double discountAmount;
  final double finalAmount;

  const VoucherApplyResult({
    required this.code,
    required this.discountAmount,
    required this.finalAmount,
  });
}

class VoucherInputWidget extends StatefulWidget {
  final int accommodationId;
  final double orderAmount;
  final ValueChanged<VoucherApplyResult?> onApplied;

  const VoucherInputWidget({
    super.key,
    required this.accommodationId,
    required this.orderAmount,
    required this.onApplied,
  });

  @override
  State<VoucherInputWidget> createState() => _VoucherInputWidgetState();
}

class _VoucherInputWidgetState extends State<VoucherInputWidget> {
  final TextEditingController _controller = TextEditingController();
  bool _checking = false;
  String? _feedback;
  bool _isValid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _validateCode() async {
    final code = _controller.text.trim();
    if (code.isEmpty) {
      widget.onApplied(null);
      setState(() {
        _feedback = null;
        _isValid = false;
      });
      return;
    }

    setState(() {
      _checking = true;
      _feedback = null;
    });
    try {
      final repo = VoucherRepository(getIt<Dio>());
      final res = await repo.validateVoucher(
        code: code,
        accommodationId: widget.accommodationId,
        orderAmount: widget.orderAmount,
      );
      final data = res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
      if (!mounted) return;
      if (data != null && safeAsBool(data['valid'])) {
        final applied = VoucherApplyResult(
          code: safeAsString(data['code'], fallback: code.toUpperCase()),
          discountAmount: safeAsDouble(data['discountAmount']),
          finalAmount: safeAsDouble(data['finalAmount'], fallback: widget.orderAmount),
        );
        widget.onApplied(applied);
        setState(() {
          _isValid = true;
          _feedback = 'Áp dụng thành công: giảm ${applied.discountAmount.toStringAsFixed(0)} VND';
        });
      }
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map && e.response?.data['message'] != null)
          ? e.response!.data['message'].toString()
          : 'Mã voucher không hợp lệ hoặc đã hết lượt.';
      widget.onApplied(null);
      setState(() {
        _isValid = false;
        _feedback = msg;
      });
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Mã khuyến mãi (Voucher)',
                  hintText: 'VD: SUMMER2026',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _checking ? null : _validateCode,
              child: _checking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Áp dụng'),
            ),
          ],
        ),
        if (_feedback != null) ...[
          const SizedBox(height: 6),
          Text(
            _feedback!,
            style: TextStyle(
              fontSize: 12,
              color: _isValid ? Colors.green.shade700 : Colors.red.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}
