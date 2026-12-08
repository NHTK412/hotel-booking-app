import 'package:flutter/material.dart';
import 'package:hotel_booking_app/core/theme/app_colors.dart';
import 'package:hotel_booking_app/features/wallet/data/wallet_models.dart';
import 'package:hotel_booking_app/features/wallet/data/wallet_repository.dart';
import 'package:intl/intl.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> with SingleTickerProviderStateMixin {
  final WalletRepository _repo = WalletRepository();
  final NumberFormat _vndFormat = NumberFormat('#,###', 'vi_VN');

  late final TabController _tabController;
  WalletModel? _wallet;
  List<WalletTransactionModel> _transactions = [];
  List<WithdrawalRequestModel> _withdrawals = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _repo.getMyWallet(),
        _repo.getMyTransactions(),
        _repo.getMyWithdrawals(),
      ]);
      if (!mounted) return;
      setState(() {
        _wallet = results[0] as WalletModel;
        _transactions = results[1] as List<WalletTransactionModel>;
        _withdrawals = results[2] as List<WithdrawalRequestModel>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Không thể tải thông tin ví. Vui lòng thử lại.';
        _loading = false;
      });
    }
  }

  String _formatMoney(double value) => '${_vndFormat.format(value.round())} đ';

  Future<void> _openWithdrawDialog() async {
    final available = _wallet?.availableBalance ?? 0;
    final amountCtrl = TextEditingController();
    final bankCtrl = TextEditingController();
    final accNumCtrl = TextEditingController();
    final accNameCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Yêu cầu rút tiền về ngân hàng',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Số dư khả dụng: ${_formatMoney(available)} (Tối thiểu 50.000 đ)',
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số tiền muốn rút (VNĐ)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final parsed = double.tryParse((v ?? '').replaceAll(',', '').trim());
                    if (parsed == null || parsed < 50000) {
                      return 'Số tiền rút tối thiểu là 50.000 đ';
                    }
                    if (parsed > available) {
                      return 'Vượt quá số dư khả dụng';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: bankCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ngân hàng (VD: Vietcombank, MB Bank)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên ngân hàng' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: accNumCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số tài khoản',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng nhập số tài khoản' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: accNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên chủ tài khoản (không dấu)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên chủ tài khoản' : null,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      if (formKey.currentState?.validate() == true) {
                        Navigator.pop(ctx, true);
                      }
                    },
                    child: const Text('Gửi yêu cầu rút tiền'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed == true) {
      try {
        final amount = double.parse(amountCtrl.text.replaceAll(',', '').trim());
        await _repo.createWithdrawal(
          amount: amount,
          bankName: bankCtrl.text,
          bankAccountNumber: accNumCtrl.text,
          bankAccountName: accNameCtrl.text,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã gửi yêu cầu rút tiền thành công!')),
        );
        await _loadAll();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể gửi yêu cầu rút tiền: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final available = _wallet?.availableBalance ?? 0;
    final locked = _wallet?.lockedBalance ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ví của tôi'),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _loadAll, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _loadAll, child: const Text('Thử lại')),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primaryDark, AppColors.primaryLight],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Số dư khả dụng',
                            style: TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _formatMoney(available),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (locked > 0) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Đang chờ duyệt rút: ${_formatMoney(locked)}',
                              style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
                            ),
                          ],
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.primary,
                              ),
                              onPressed: available >= 50000 ? _openWithdrawDialog : null,
                              icon: const Icon(Icons.account_balance),
                              label: const Text('Rút tiền về ngân hàng'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TabBar(
                      controller: _tabController,
                      labelColor: AppColors.primary,
                      indicatorColor: AppColors.primary,
                      unselectedLabelColor: AppColors.textSecondary,
                      tabs: const [
                        Tab(text: 'Lịch sử giao dịch'),
                        Tab(text: 'Yêu cầu rút tiền'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildTransactionsList(),
                          _buildWithdrawalsList(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildTransactionsList() {
    if (_transactions.isEmpty) {
      return const Center(
        child: Text('Chưa có giao dịch ví nào.', style: TextStyle(color: Colors.black54)),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _transactions.length,
        separatorBuilder: (_, __) => const Divider(height: 16),
        itemBuilder: (context, index) {
          final tx = _transactions[index];
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: tx.isCredit ? Colors.green.shade50 : Colors.red.shade50,
              child: Icon(
                tx.isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                color: tx.isCredit ? Colors.green : Colors.red,
              ),
            ),
            title: Text(
              tx.description.isNotEmpty ? tx.description : tx.type,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Số dư sau GD: ${_formatMoney(tx.balanceAfter)}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            trailing: Text(
              '${tx.isCredit ? '+' : '-'}${_formatMoney(tx.amount)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: tx.isCredit ? Colors.green.shade700 : Colors.red.shade700,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWithdrawalsList() {
    if (_withdrawals.isEmpty) {
      return const Center(
        child: Text('Chưa có yêu cầu rút tiền nào.', style: TextStyle(color: Colors.black54)),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _withdrawals.length,
        separatorBuilder: (_, __) => const Divider(height: 16),
        itemBuilder: (context, index) {
          final w = _withdrawals[index];
          final Color statusColor = w.status == 'APPROVED'
              ? Colors.green
              : w.status == 'REJECTED'
                  ? Colors.red
                  : Colors.orange;
          final String statusText = w.status == 'APPROVED'
              ? 'Đã chuyển khoản'
              : w.status == 'REJECTED'
                  ? 'Đã từ chối'
                  : 'Chờ duyệt';
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              '${_formatMoney(w.amount)} • ${w.bankName}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${w.bankAccountNumber} (${w.bankAccountName})'
              '${w.adminNote != null && w.adminNote!.isNotEmpty ? '\nGhi chú: ${w.adminNote}' : ''}',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                statusText,
                style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          );
        },
      ),
    );
  }
}
