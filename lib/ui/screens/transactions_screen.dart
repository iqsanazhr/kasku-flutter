import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_config.dart';
import '../../core/utils/icon_mapper.dart';
import '../../data/preferences/user_preferences.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';
import '../components/add_transaction_sheet.dart';
import '../components/feature_tutorial_overlay.dart';
import '../components/top_notif.dart';

enum TransactionFilter {
  all('Semua'),
  expense('Pengeluaran'),
  income('Pemasukan');

  final String label;
  const TransactionFilter(this.label);
}

class TransactionsScreen extends StatefulWidget {
  final ValueChanged<int> onTransactionClick;

  const TransactionsScreen({
    super.key,
    required this.onTransactionClick,
  });

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  TransactionFilter _selectedFilter = TransactionFilter.all;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  int _tutorialStepIndex = 0;
  final _statsKey = GlobalKey();
  final _searchFilterKey = GlobalKey();
  final _listKey = GlobalKey();
  final _fabKey = GlobalKey();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(TransactionModel tx, KasKuRepository repo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text(
          'Transaksi "${tx.title}" senilai ${formatRupiah(tx.amount)} akan dihapus dan saldo dompet ${tx.accountName} akan disesuaikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppColors.monzoExpenseRed, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await repo.deleteTransaction(tx);
      TopNotif.showSuccess('Transaksi Dihapus', '"${tx.title}" berhasil dihapus.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<KasKuRepository>();
    final userPrefs = context.watch<UserPreferences>();
    context.watch<CurrencyConfig>();

    final filtered = repo.transactions.where((tx) {
      final matchesFilter = switch (_selectedFilter) {
        TransactionFilter.all => true,
        TransactionFilter.expense => tx.type == TransactionType.expense,
        TransactionFilter.income => tx.type == TransactionType.income,
      };
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          tx.title.toLowerCase().contains(q) ||
          tx.categoryName.toLowerCase().contains(q) ||
          tx.accountName.toLowerCase().contains(q);
      return matchesFilter && matchesSearch;
    }).toList();

    final totalIncome = filtered
        .where((t) => t.type == TransactionType.income)
        .fold<double>(0.0, (s, t) => s + t.amount);
    final totalExpense = filtered
        .where((t) => t.type == TransactionType.expense)
        .fold<double>(0.0, (s, t) => s + t.amount);

    final tutorialSteps = [
      TutorialStep(
        id: 'tx_stats',
        title: 'Ringkasan Mutasi Kas',
        description:
            'Pantau akumulasi total pemasukan dan pengeluaran secara real-time sesuai dengan pencarian atau filter yang sedang aktif.',
        category: 'Histori',
        icon: Icons.trending_up_rounded,
        targetKey: _statsKey,
      ),
      TutorialStep(
        id: 'tx_search_filter',
        title: 'Pencarian & Filter Transaksi',
        description:
            'Cari mutasi berdasarkan nama toko/keterangan, serta beralih cepat antara kategori Semua, Pengeluaran, dan Pemasukan.',
        category: 'Pencarian',
        icon: Icons.search_rounded,
        targetKey: _searchFilterKey,
      ),
      TutorialStep(
        id: 'tx_list',
        title: 'Daftar Riwayat Mutasi',
        description:
            'Ketuk transaksi mana saja untuk melihat rincian lengkap atau menghapus catatan mutasi.',
        category: 'Daftar',
        icon: Icons.receipt_long_rounded,
        targetKey: _listKey,
      ),
      TutorialStep(
        id: 'tx_fab',
        title: 'Tambah Transaksi Baru',
        description:
            'Gunakan tombol merah (+) ini untuk mencatat transaksi manual atau memakai fitur Catat Cepat AI.',
        category: 'Aksi',
        icon: Icons.add_rounded,
        targetKey: _fabKey,
      ),
    ];

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 14, 18, 10),
                child: Text(
                  'Riwayat Transaksi',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.monzoTextPrimary,
                  ),
                ),
              ),
              Padding(
                key: _statsKey,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'Pemasukan',
                        value: '+${formatRupiah(totalIncome)}',
                        color: AppColors.monzoIncomeGreen,
                        bgColor: AppColors.monzoIncomeContainer,
                        icon: Icons.trending_up_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricCard(
                        label: 'Pengeluaran',
                        value: '-${formatRupiah(totalExpense)}',
                        color: AppColors.monzoExpenseRed,
                        bgColor: AppColors.monzoCoralPillLight,
                        icon: Icons.trending_down_rounded,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                key: _searchFilterKey,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: InputDecoration(
                        hintText: 'Cari transaksi, kategori, atau dompet...',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.monzoTextTertiary,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.monzoTeal,
                          size: 20,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              )
                            : null,
                        filled: true,
                        fillColor: AppColors.monzoSurface,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.monzoBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.monzoBorder),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: TransactionFilter.values.map((filter) {
                        final isSelected = _selectedFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedFilter = filter),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.monzoTeal
                                    : AppColors.monzoSurface,
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.monzoTeal
                                      : AppColors.monzoBorder,
                                ),
                              ),
                              child: Text(
                                filter.label,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.monzoTextSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                key: _listKey,
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: const BoxDecoration(
                                  color: AppColors.monzoElevated,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.receipt_long_rounded,
                                  size: 30,
                                  color: AppColors.monzoTextSecondary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Belum Ada Mutasi',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: AppColors.monzoTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Catat transaksi baru atau ubah filter pencarian untuk melihat riwayat keuanganmu.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.monzoTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final tx = filtered[index];
                          final isExp = tx.type == TransactionType.expense;
                          final catColor = Color(tx.categoryColor);
                          final dStr = DateFormat('dd MMM yyyy • HH:mm', 'id_ID')
                              .format(DateTime.fromMillisecondsSinceEpoch(tx.date));

                          return GestureDetector(
                            onTap: () => widget.onTransactionClick(tx.id),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.monzoSurface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.monzoBorder),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: catColor.withOpacity(0.14),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Icon(
                                      mapIconName(tx.categoryIcon),
                                      color: catColor,
                                      size: 21,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tx.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.5,
                                            color: AppColors.monzoTextPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${tx.categoryName} • ${tx.accountName}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.monzoTextSecondary,
                                          ),
                                        ),
                                        Text(
                                          dStr,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.monzoTextTertiary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${isExp ? '-' : '+'}${formatRupiah(tx.amount)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: isExp
                                              ? AppColors.monzoExpenseRed
                                              : AppColors.monzoIncomeGreen,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      GestureDetector(
                                        onTap: () => _confirmDelete(tx, repo),
                                        child: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18,
                                          color: AppColors.monzoTextTertiary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        Positioned(
          right: 20,
          bottom: 96,
          child: FloatingActionButton(
            key: _fabKey,
            backgroundColor: AppColors.monzoCoral,
            foregroundColor: Colors.white,
            elevation: 4,
            shape: const CircleBorder(),
            onPressed: () => showAddTransactionSheet(context),
            child: const Icon(Icons.add_rounded, size: 28),
          ),
        ),
        if (!userPrefs.isTutorialTransactionsCompleted)
          FeatureTutorialOverlay(
            steps: tutorialSteps,
            currentStepIndex: _tutorialStepIndex,
            onNext: () => setState(() => _tutorialStepIndex++),
            onBack: () => setState(() => _tutorialStepIndex--),
            onSkip: () => userPrefs.setTutorialTransactionsCompleted(true),
            onFinish: () => userPrefs.setTutorialTransactionsCompleted(true),
          ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bgColor;
  final IconData icon;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.monzoSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.monzoBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.monzoTextSecondary,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
