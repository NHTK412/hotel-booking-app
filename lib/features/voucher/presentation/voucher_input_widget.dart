import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:hotel_booking_app/core/di/service_locator.dart';
import 'package:hotel_booking_app/core/models/json_parsers.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/features/voucher/data/voucher_repository.dart';
import 'package:hotel_booking_app/features/voucher/data/voucher_wallet_model.dart';
import 'package:intl/intl.dart';

class VoucherApplyResult {
  final String code;
  final double discountAmount;
  final double finalAmount;
  final bool fromWallet;

  const VoucherApplyResult({
    required this.code,
    required this.discountAmount,
    required this.finalAmount,
    this.fromWallet = false,
  });
}

class VoucherInputWidget extends StatefulWidget {
  final int? accommodationId;
  final double orderAmount;
  final VoucherApplyResult? appliedVoucher;
  final ValueChanged<VoucherApplyResult?> onApplied;

  const VoucherInputWidget({
    super.key,
    required this.accommodationId,
    required this.orderAmount,
    required this.appliedVoucher,
    required this.onApplied,
  });

  @override
  State<VoucherInputWidget> createState() => _VoucherInputWidgetState();
}

class _VoucherInputWidgetState extends State<VoucherInputWidget> {
  final TextEditingController _controller = TextEditingController();
  final VoucherRepository _repo = VoucherRepository(getIt<Dio>());

  bool _checking = false;
  bool _savingToWallet = false;
  bool _savedCurrentToWallet = false;
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _validateAndApply(String rawCode, {bool fromWallet = false}) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _errorText = 'Vui lòng nhập mã giảm giá.');
      return;
    }
    if (widget.accommodationId == null || widget.accommodationId! <= 0) {
      setState(() => _errorText = 'Không xác định được cơ sở lưu trú để kiểm tra mã.');
      return;
    }

    setState(() {
      _checking = true;
      _errorText = null;
    });
    try {
      final res = await _repo.validateVoucher(
        code: code,
        accommodationId: widget.accommodationId!,
        orderAmount: widget.orderAmount,
      );
      final data =
          res.data is Map ? res.data['data'] as Map<String, dynamic>? : null;
      if (!mounted) return;
      if (data != null && safeAsBool(data['valid'])) {
        final applied = VoucherApplyResult(
          code: safeAsString(data['code'], fallback: code),
          discountAmount: safeAsDouble(data['discountAmount']),
          finalAmount: safeAsDouble(
            data['finalAmount'],
            fallback: widget.orderAmount,
          ),
          fromWallet: fromWallet,
        );
        _controller.text = applied.code;
        setState(() {
          _errorText = null;
          _savedCurrentToWallet = fromWallet;
        });
        widget.onApplied(applied);
      } else {
        setState(() => _errorText = 'Mã giảm giá không hợp lệ.');
      }
    } on DioException catch (e) {
      if (!mounted) return;
      final msg =
          (e.response?.data is Map && e.response?.data['message'] != null)
              ? e.response!.data['message'].toString()
              : 'Mã giảm giá không hợp lệ hoặc không đủ điều kiện.';
      setState(() => _errorText = msg);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorText = 'Không thể kiểm tra mã lúc này.');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _saveAppliedToWallet() async {
    final code = widget.appliedVoucher?.code;
    if (code == null || _savingToWallet || _savedCurrentToWallet) return;
    setState(() => _savingToWallet = true);
    try {
      await _repo.saveVoucherToWallet(code);
      if (!mounted) return;
      setState(() => _savedCurrentToWallet = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã lưu mã $code vào ví voucher.'),
          backgroundColor: AppColors.success,
        ),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      final msg =
          (e.response?.data is Map && e.response?.data['message'] != null)
              ? e.response!.data['message'].toString()
              : 'Không thể lưu mã vào ví.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _savingToWallet = false);
    }
  }

  void _removeVoucher() {
    _controller.clear();
    setState(() {
      _errorText = null;
      _savedCurrentToWallet = false;
    });
    widget.onApplied(null);
  }

  Future<void> _openWalletPicker() async {
    final selected = await showModalBottomSheet<UserVoucherWalletItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _VoucherWalletPickerSheet(
        repo: _repo,
        accommodationId: widget.accommodationId,
        orderAmount: widget.orderAmount,
        selectedCode: widget.appliedVoucher?.code,
      ),
    );

    if (selected != null && mounted) {
      await _validateAndApply(selected.code, fromWallet: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final applied = widget.appliedVoucher;
    final formatter = NumberFormat('#,###');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.confirmation_number_outlined,
                size: 19,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              const Text(
                'Mã giảm giá',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _checking ? null : _openWalletPicker,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: const Size(48, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Chọn từ ví',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (applied != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          applied.code,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Giảm ${formatter.format(applied.discountAmount)} đ',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!_savedCurrentToWallet)
                    TextButton(
                      onPressed: _savingToWallet ? null : _saveAppliedToWallet,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(48, 36),
                      ),
                      child: _savingToWallet
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              'Lưu ví',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                    ),
                  IconButton(
                    onPressed: _removeVoucher,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    tooltip: 'Gỡ mã giảm giá',
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (val) => _validateAndApply(val),
                    onChanged: (_) {
                      if (_errorText != null) {
                        setState(() => _errorText = null);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'Nhập mã khuyến mãi',
                      hintStyle: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textMuted,
                      ),
                      filled: true,
                      fillColor: AppColors.surfaceSoft,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _errorText != null
                              ? AppColors.danger
                              : AppColors.border,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _errorText != null
                              ? AppColors.danger
                              : AppColors.border,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _errorText != null
                              ? AppColors.danger
                              : AppColors.primary,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _checking
                        ? null
                        : () => _validateAndApply(_controller.text),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _checking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Áp dụng'),
                  ),
                ),
              ],
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 6),
              Text(
                _errorText!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _VoucherWalletPickerSheet extends StatefulWidget {
  final VoucherRepository repo;
  final int? accommodationId;
  final double orderAmount;
  final String? selectedCode;

  const _VoucherWalletPickerSheet({
    required this.repo,
    required this.accommodationId,
    required this.orderAmount,
    this.selectedCode,
  });

  @override
  State<_VoucherWalletPickerSheet> createState() =>
      _VoucherWalletPickerSheetState();
}

class _VoucherWalletPickerSheetState extends State<_VoucherWalletPickerSheet> {
  List<UserVoucherWalletItem> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await widget.repo.getMyVoucherWallet(
        accommodationId: widget.accommodationId,
        orderAmount: widget.orderAmount,
      );
      if (!mounted) return;
      // Chỉ hiện các mã còn khả dụng (hoặc chưa đủ đơn tối thiểu) trước, đẩy mã đã dùng/hết hạn ra sau
      final filtered = list.where((e) => e.isAvailable).toList()
        ..sort((a, b) {
          if (a.eligibleForOrder != b.eligibleForOrder) {
            return a.eligibleForOrder ? -1 : 1;
          }
          return (b.estimatedDiscount ?? 0)
              .compareTo(a.estimatedDiscount ?? 0);
        });
      setState(() {
        _items = filtered;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không thể tải ví voucher.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,###');
    return DraggableScrollableSheet(
      initialChildSize: 0.62,
      minChildSize: 0.4,
      maxChildSize: 0.85,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  const Text(
                    'Chọn mã từ ví voucher',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: _loading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
                    )
                  : _error != null
                      ? Center(
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : _items.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'Chưa có mã giảm giá nào trong ví áp dụng cho đơn này.\nBạn có thể nhập trực tiếp mã khuyến mãi ở màn thanh toán.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            )
                          : ListView.separated(
                              controller: scrollController,
                              padding: const EdgeInsets.all(16),
                              itemCount: _items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final item = _items[index];
                                final isSelected =
                                    widget.selectedCode == item.code;
                                final discountText = item.discountType ==
                                        'PERCENTAGE'
                                    ? 'Giảm ${item.discountValue.toStringAsFixed(0)}%'
                                    : 'Giảm ${formatter.format(item.discountValue)} đ';

                                return Opacity(
                                  opacity: item.eligibleForOrder ? 1 : 0.55,
                                  child: InkWell(
                                    onTap: item.eligibleForOrder
                                        ? () => Navigator.pop(context, item)
                                        : null,
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.primarySoft
                                            : AppColors.surface,
                                        borderRadius:
                                            BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.primary
                                              : AppColors.border,
                                          width: isSelected ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Container(
                                                      padding:
                                                          const EdgeInsets
                                                              .symmetric(
                                                        horizontal: 7,
                                                        vertical: 2,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: item.isPlatform
                                                            ? AppColors
                                                                .primarySoft
                                                            : AppColors
                                                                .surfaceMuted,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(6),
                                                      ),
                                                      child: Text(
                                                        item.isPlatform
                                                            ? 'Mã sàn'
                                                            : 'Mã khách sạn',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: item.isPlatform
                                                              ? AppColors.primary
                                                              : AppColors
                                                                  .textPrimary,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Flexible(
                                                      child: Text(
                                                        item.code,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color:
                                                              AppColors.primary,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  discountText,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                if (item.eligibleForOrder &&
                                                    item.estimatedDiscount !=
                                                        null)
                                                  Text(
                                                    'Tiết kiệm ${formatter.format(item.estimatedDiscount)} đ',
                                                    style: const TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: AppColors.success,
                                                    ),
                                                  )
                                                else if (item.ineligibleReason !=
                                                    null)
                                                  Text(
                                                    item.ineligibleReason!,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppColors.danger,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          if (item.eligibleForOrder)
                                            Icon(
                                              isSelected
                                                  ? Icons.check_circle_rounded
                                                  : Icons
                                                      .radio_button_unchecked_rounded,
                                              color: isSelected
                                                  ? AppColors.primary
                                                  : AppColors.textMuted,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        );
      },
    );
  }
}
