import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_booking_app/core/di/service_locator.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/features/voucher/data/voucher_repository.dart';
import 'package:hotel_booking_app/features/voucher/data/voucher_wallet_model.dart';
import 'package:intl/intl.dart';

class VoucherWalletScreen extends StatefulWidget {
  const VoucherWalletScreen({super.key});

  @override
  State<VoucherWalletScreen> createState() => _VoucherWalletScreenState();
}

class _VoucherWalletScreenState extends State<VoucherWalletScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _codeController = TextEditingController();
  final VoucherRepository _repo = VoucherRepository(getIt<Dio>());

  List<UserVoucherWalletItem> _items = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadWallet();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _loadWallet() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _repo.getMyVoucherWallet();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không thể tải ví voucher. Vui lòng thử lại.';
        _loading = false;
      });
    }
  }

  Future<void> _saveCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      _showSnack('Vui lòng nhập mã khuyến mãi.', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final saved = await _repo.saveVoucherToWallet(code);
      if (!mounted) return;
      _codeController.clear();
      _showSnack('Đã lưu mã ${saved.code} vào ví voucher.');
      await _loadWallet();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg =
          (e.response?.data is Map && e.response?.data['message'] != null)
              ? e.response!.data['message'].toString()
              : 'Mã khuyến mãi không hợp lệ hoặc đã hết hạn.';
      _showSnack(msg, isError: true);
    } catch (_) {
      if (!mounted) return;
      _showSnack('Không thể lưu mã khuyến mãi.', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableItems = _items.where((e) => e.isAvailable).toList();
    final historyItems = _items.where((e) => !e.isAvailable).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Ví voucher'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: 'Có thể dùng (${availableItems.length})'),
            Tab(text: 'Đã dùng / Hết hạn (${historyItems.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildSaveCodeBar(),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: _loadWallet,
                              child: const Text('Thử lại'),
                            ),
                          ],
                        ),
                      )
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildList(
                            availableItems,
                            emptyText:
                                'Bạn chưa có mã giảm giá nào khả dụng.\nNhập mã bên trên để lưu vào ví.',
                          ),
                          _buildList(
                            historyItems,
                            emptyText: 'Chưa có mã nào đã dùng hoặc hết hạn.',
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveCodeBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _codeController,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _saveCode(),
              decoration: InputDecoration(
                hintText: 'Nhập mã khuyến mãi để lưu vào ví',
                hintStyle: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textMuted,
                ),
                filled: true,
                fillColor: AppColors.surfaceSoft,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _saving ? null : _saveCode,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Lưu mã'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    List<UserVoucherWalletItem> list, {
    required String emptyText,
  }) {
    if (list.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadWallet,
        child: ListView(
          children: [
            SizedBox(
              height: 360,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.confirmation_number_outlined,
                        size: 52,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        emptyText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadWallet,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _VoucherWalletCard(item: list[index]),
      ),
    );
  }
}

class _VoucherWalletCard extends StatelessWidget {
  final UserVoucherWalletItem item;

  const _VoucherWalletCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,###');
    final discountText = item.discountType == 'PERCENTAGE'
        ? 'Giảm ${item.discountValue.toStringAsFixed(0)}%'
        : 'Giảm ${formatter.format(item.discountValue)} đ';
    final maxCapText =
        (item.discountType == 'PERCENTAGE' && item.maxDiscountAmount != null)
            ? 'Tối đa ${formatter.format(item.maxDiscountAmount)} đ'
            : null;
    final expiryText = item.endAt != null
        ? 'HSD: ${DateFormat('dd/MM/yyyy').format(item.endAt!)}'
        : '';

    final bool dimmed = !item.isAvailable;

    return Opacity(
      opacity: dimmed ? 0.62 : 1,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: dimmed ? AppColors.border : AppColors.primaryBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: item.isPlatform
                                ? AppColors.primarySoft
                                : AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.isPlatform
                                ? 'Mã của sàn'
                                : (item.accommodationName ?? 'Mã khách sạn'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: item.isPlatform
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      if (item.isGifted) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.successSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Được tặng',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.success,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  item.code,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              maxCapText != null ? '$discountText ($maxCapText)' : discountText,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  item.minOrderValue > 0
                      ? 'Đơn tối thiểu ${formatter.format(item.minOrderValue)} đ'
                      : 'Áp dụng mọi đơn đặt phòng',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (expiryText.isNotEmpty)
                  Text(
                    expiryText,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
            if (dimmed && item.ineligibleReason != null) ...[
              const SizedBox(height: 6),
              Text(
                item.ineligibleReason!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
