import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_config.dart';
import '../../core/utils/icon_mapper.dart';
import '../../data/preferences/user_preferences.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';
import '../components/apple_components.dart';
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
  final VoidCallback onNavigateToScanner;

  const TransactionsScreen({
    super.key,
    required this.onTransactionClick,
    required this.onNavigateToScanner,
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _dateGroupLabel(int timestampMs) {
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDay = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(txDay).inDays;
    if (diff == 0) return 'Hari Ini';
    if (diff == 1) return 'Kemarin';
    return DateFormat('dd MMMM yyyy', 'id_ID').format(dt);
  }

  Future<void> _confirmDelete(TransactionModel tx, KasKuRepository repo) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.monzoSurface,
      shape: const ContinuousRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(64)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.monzoBorder,
                borderRadius: BorderRadius.circular(100),
              ),
            ),
            const Text(
              'Hapus Transaksi?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.monzoTextPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Transaksi "${tx.title}" senilai ${formatRupiah(tx.amount)} akan dihapus dan saldo dompet ${tx.accountName} dikembalikan.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.monzoTextSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: CopilotSoftButton(
                    label: 'BATAL',
                    isPrimary: false,
                    onTap: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CopilotSoftButton(
                    label: 'HAPUS',
                    customColor: AppColors.monzoExpenseRed,
                    onTap: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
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

    // Group transactions by date label preserving chronological order
    final grouped = <String, List<TransactionModel>>{};
    for (final tx in filtered) {
      final key = _dateGroupLabel(tx.date);
      grouped.putIfAbsent(key, () => []).add(tx);
    }
    final groupKeys = grouped.keys.toList();

    final tutorialSteps = [
      TutorialStep(
        id: 'tx_stats',
        title: 'Ringkasan Mutasi Kas',
        description:
            'Pantau akumulasi total pemasukan dan pengeluaran secara real-time sesuai filter yang sedang aktif.',
        category: 'Histori',
        icon: Icons.trending_up_rounded,
        targetKey: _statsKey,
      ),
      TutorialStep(
        id: 'tx_search_filter',
        title: 'Pencarian & Filter Cerdas',
        description:
            'Cari mutasi berdasarkan nama merchant, kategori, atau dompet, serta saring antara Semua, Pengeluaran, dan Pemasukan.',
        category: 'Pencarian',
        icon: Icons.search_rounded,
        targetKey: _searchFilterKey,
      ),
      TutorialStep(
        id: 'tx_list',
        title: 'Riwayat Dikelompokkan per Tanggal',
        description:
            'Transaksi disusun rapi berdasarkan hari lengkap dengan subtotal harian. Ketuk item untuk melihat detailnya.',
        category: 'Daftar',
        icon: Icons.receipt_long_rounded,
        targetKey: _listKey,
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          const CopilotAtmosphericBackdrop(height: 230),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header on Atmospheric Blue
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Riwayat Transaksi',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                      PressableScale(
                        onTap: widget.onNavigateToScanner,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.20),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(color: Colors.white.withOpacity(0.35)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.document_scanner_rounded,
                                  color: Colors.white, size: 15),
                              SizedBox(width: 6),
                              Text(
                                'Scan Struk',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Floating Summary Metric Cards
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

                // Search & Filter
                Padding(
                  key: _searchFilterKey,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      Container(
                        decoration: ShapeDecoration(
                          color: AppColors.monzoSurface,
                          shape: AppColors.squircle(
                            16,
                            side: const BorderSide(color: AppColors.monzoBorder, width: 0.7),
                          ),
                          shadows: const [
                            BoxShadow(
                              color: Color(0x0D143352),
                              blurRadius: 10,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: TextField(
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
                              color: AppColors.copilotBlue,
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
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: TransactionFilter.values.map((filter) {
                          final isSelected = _selectedFilter == filter;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: PressableScale(
                              onTap: () => setState(() => _selectedFilter = filter),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                curve: EmilCurves.easeOut,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.copilotBlueSoft
                                      : AppColors.monzoSurface,
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.copilotBlueBorder
                                        : AppColors.monzoBorder,
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  filter.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? AppColors.copilotBlue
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

                // Grouped Transaction List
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
                                  decoration: ShapeDecoration(
                                    color: AppColors.monzoElevated,
                                    shape: AppColors.squircle(20),
                                  ),
                                  child: const Icon(
                                    Icons.receipt_long_rounded,
                                    size: 28,
                                    color: AppColors.monzoTextTertiary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Belum Ada Mutasi',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                    color: AppColors.monzoTextPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Ketuk tombol (+) biru di kanan bawah untuk mencatat transaksi baru.',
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
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 118),
                          itemCount: groupKeys.length,
                          itemBuilder: (context, gIdx) {
                            final dateLabel = groupKeys[gIdx];
                            final items = grouped[dateLabel]!;
                            final dayNet = items.fold<double>(
                              0.0,
                              (s, tx) => s + (tx.type == TransactionType.income ? tx.amount : -tx.amount),
                            );

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          dateLabel.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.7,
                                            color: AppColors.monzoTextTertiary,
                                          ),
                                        ),
                                        Text(
                                          '${dayNet >= 0 ? '+' : ''}${formatRupiah(dayNet)}',
                                          style: AppTheme.monoAmount(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: dayNet >= 0
                                                ? AppColors.monzoIncomeGreen
                                                : AppColors.monzoTextSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  AppleCard(
                                    cornerRadius: 24,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    child: ListView.separated(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: items.length,
                                      separatorBuilder: (_, __) => const Divider(
                                        color: AppColors.monzoBorder,
                                        height: 18,
                                      ),
                                      itemBuilder: (_, idx) {
                                        final tx = items[idx];
                                        final isExp = tx.type == TransactionType.expense;
                                        final catColor = Color(tx.categoryColor);
                                        final timeStr = DateFormat('HH:mm', 'id_ID').format(
                                          DateTime.fromMillisecondsSinceEpoch(tx.date),
                                        );

                                        return PressableScale(
                                          pressedScale: 0.985,
                                          onTap: () => widget.onTransactionClick(tx.id),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 40,
                                                height: 40,
                                                decoration: ShapeDecoration(
                                                  color: catColor.withOpacity(0.12),
                                                  shape: AppColors.squircle(12),
                                                ),
                                                child: Icon(
                                                  mapIconName(tx.categoryIcon),
                                                  color: catColor,
                                                  size: 19,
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
                                                        fontWeight: FontWeight.w600,
                                                        fontSize: 14,
                                                        color: AppColors.monzoTextPrimary,
                                                      ),
                                                    ),
                                                    Text(
                                                      '${tx.categoryName} • ${tx.accountName} • $timeStr',
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        color: AppColors.monzoTextTertiary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Column(
                                                crossAxisAlignment: CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    '${isExp ? '-' : '+'}${formatRupiah(tx.amount)}',
                                                    style: AppTheme.monoAmount(
                                                      fontSize: 13.5,
                                                      fontWeight: FontWeight.w600,
                                                      color: isExp
                                                          ? AppColors.monzoTextPrimary
                                                          : AppColors.monzoIncomeGreen,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  PressableScale(
                                                    onTap: () => _confirmDelete(tx, repo),
                                                    child: const Icon(
                                                      Icons.delete_outline_rounded,
                                                      size: 17,
                                                      color: AppColors.monzoTextTertiary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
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
      ),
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
    return AppleCard(
      cornerRadius: 20,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.monzoTextTertiary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.monoAmount(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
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
