import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_config.dart';
import '../../core/utils/icon_mapper.dart';
import '../../data/preferences/user_preferences.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';
import '../../providers/ai_insights_provider.dart';
import '../components/add_transaction_sheet.dart';
import '../components/feature_tutorial_overlay.dart';
import '../components/wallet_manager_sheet.dart';

class _WalletBranding {
  final String badgeLabel;
  final String fullLabel;
  final IconData icon;

  const _WalletBranding(this.badgeLabel, this.fullLabel, this.icon);
}

class _CardStackItem {
  final String id;
  final bool isCumulative;
  final String title;
  final double balance;
  final String cardholderName;
  final _WalletBranding branding;
  final Color cardColor;

  const _CardStackItem({
    required this.id,
    required this.isCumulative,
    required this.title,
    required this.balance,
    required this.cardholderName,
    required this.branding,
    required this.cardColor,
  });
}

class DashboardScreen extends StatefulWidget {
  final VoidCallback onNavigateToTransactions;
  final VoidCallback onNavigateToScanner;
  final VoidCallback onNavigateToInsights;
  final VoidCallback onNavigateToSettings;
  final VoidCallback onNavigateToAiChat;
  final ValueChanged<int> onTransactionClick;

  const DashboardScreen({
    super.key,
    required this.onNavigateToTransactions,
    required this.onNavigateToScanner,
    required this.onNavigateToInsights,
    required this.onNavigateToSettings,
    required this.onNavigateToAiChat,
    required this.onTransactionClick,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  bool _isBalanceVisible = true;
  int _selectedBarIndex = -1;
  int _cardRotationOffset = 0;
  double _dragOffsetY = 0.0;
  bool _isCycling = false;

  int _tutorialStepIndex = 0;
  final _cardStackKey = GlobalKey();
  final _actionPillsKey = GlobalKey();
  final _cashFlowKey = GlobalKey();
  final _aiButtonKey = GlobalKey();

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour <= 10) return 'Selamat Pagi';
    if (hour >= 11 && hour <= 14) return 'Selamat Siang';
    if (hour >= 15 && hour <= 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  _WalletBranding _getWalletBranding(AccountModel acc) {
    final nameUpper = acc.name.toUpperCase();
    if (acc.type.toUpperCase() == 'BANK' ||
        nameUpper.contains('BCA') ||
        nameUpper.contains('BRI') ||
        nameUpper.contains('BNI') ||
        nameUpper.contains('MANDIRI') ||
        nameUpper.contains('JAGO')) {
      return _WalletBranding('BANK', acc.name.toUpperCase(), Icons.account_balance_rounded);
    }
    if (acc.type.toUpperCase() == 'E_WALLET' ||
        nameUpper.contains('DANA') ||
        nameUpper.contains('GOPAY') ||
        nameUpper.contains('OVO') ||
        nameUpper.contains('SHOPEE')) {
      return _WalletBranding('E-WALLET', acc.name.toUpperCase(), Icons.account_balance_wallet_rounded);
    }
    return _WalletBranding('TUNAI', acc.name.toUpperCase(), Icons.payments_rounded);
  }

  Color _getCardColor(AccountModel acc) {
    final upper = acc.name.toUpperCase();
    final typeUpper = acc.type.toUpperCase();
    if (typeUpper == 'CASH' || upper.contains('TUNAI') || upper.contains('CASH')) {
      return AppColors.monzoNavy;
    }
    if (typeUpper == 'E_WALLET' ||
        upper.contains('DANA') ||
        upper.contains('GOPAY') ||
        upper.contains('OVO')) {
      return const Color(0xFF0284C7);
    }
    if (typeUpper == 'BANK' ||
        upper.contains('BRI') ||
        upper.contains('BCA') ||
        upper.contains('BANK')) {
      return const Color(0xFF123466);
    }
    return AppColors.monzoNavy;
  }

  List<_CardStackItem> _buildCardStack(
    List<AccountModel> accounts,
    double totalBalance,
    String userName,
  ) {
    final holder = (userName.trim().isEmpty ? 'BUDI' : userName.trim()).toUpperCase();
    final cumulative = _CardStackItem(
      id: 'cumulative',
      isCumulative: true,
      title: 'Total Saldo',
      balance: totalBalance,
      cardholderName: holder,
      branding: const _WalletBranding(
        'KUMULATIF',
        'TOTAL SALDO',
        Icons.account_balance_wallet_rounded,
      ),
      cardColor: AppColors.monzoCoral,
    );

    final accountCards = accounts.isEmpty
        ? [
            _CardStackItem(
              id: 'flex_default',
              isCumulative: false,
              title: 'KasKu Tunai',
              balance: 0.0,
              cardholderName: holder,
              branding: const _WalletBranding('TUNAI', 'KASKU TUNAI', Icons.payments_rounded),
              cardColor: AppColors.monzoNavy,
            ),
          ]
        : accounts
            .map((acc) => _CardStackItem(
                  id: 'account_${acc.id}',
                  isCumulative: false,
                  title: acc.name,
                  balance: acc.balance,
                  cardholderName: holder,
                  branding: _getWalletBranding(acc),
                  cardColor: _getCardColor(acc),
                ))
            .toList();

    final base = [cumulative, ...accountCards];
    if (base.isEmpty) return base;
    final rot = _cardRotationOffset % base.length;
    return [...base.sublist(rot), ...base.sublist(0, rot)];
  }

  void _cycleCardToBack(int stackLength) {
    if (_isCycling || stackLength <= 1) return;
    setState(() {
      _isCycling = true;
      _dragOffsetY = 0;
      _cardRotationOffset = (_cardRotationOffset + 1) % stackLength;
    });
    Future.delayed(const Duration(milliseconds: 220), () {
      if (mounted) setState(() => _isCycling = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<KasKuRepository>();
    final userPrefs = context.watch<UserPreferences>();
    final insights = context.watch<AiInsightsProvider>();
    context.watch<CurrencyConfig>();

    final accounts = repo.accounts;
    final allTransactions = repo.transactions;
    final recentTransactions = allTransactions.take(5).toList();
    final totalBalance = accounts.fold<double>(0.0, (s, a) => s + a.balance);

    final userName = userPrefs.userName;
    final userInitial = userName.trim().isNotEmpty
        ? userName.trim()[0].toUpperCase()
        : 'K';

    final cardStack = _buildCardStack(accounts, totalBalance, userName);
    final weeklyData = insights.getWeeklyData(allTransactions);
    final weekIncome = weeklyData.fold<double>(0.0, (s, d) => s + d.income);
    final weekExpense = weeklyData.fold<double>(0.0, (s, d) => s + d.expense);
    final weekNet = weekIncome - weekExpense;

    final tutorialSteps = [
      TutorialStep(
        id: 'card_stack',
        title: 'Tumpukan Kartu & Saldo',
        description:
            'Pantau saldo kumulatif atau geser ke bawah untuk melihat masing-masing dompet & rekening bank milikmu. Kamu juga bisa mengetuk ikon mata untuk menyembunyikan saldo.',
        category: 'Dompet',
        icon: Icons.credit_card_rounded,
        targetKey: _cardStackKey,
      ),
      TutorialStep(
        id: 'action_pills',
        title: 'Aksi Catat & Kelola Kas',
        description:
            "Tekan 'Catat Kas' untuk menambah pemasukan atau pengeluaran baru dengan cepat, atau tombol 'Dompet' untuk mengelola daftar rekening.",
        category: 'Transaksi',
        icon: Icons.add_rounded,
        targetKey: _actionPillsKey,
      ),
      TutorialStep(
        id: 'cash_flow',
        title: 'Grafik Arus Kas 7 Hari',
        description:
            'Visualisasi arus kas masuk vs keluar dalam sepekan terakhir. Ketuk diagram batang harian untuk melihat rincian angka surplus atau defisit.',
        category: 'Analisis',
        icon: Icons.trending_up_rounded,
        targetKey: _cashFlowKey,
      ),
      TutorialStep(
        id: 'ai_button',
        title: 'Asisten KasKu AI',
        description:
            'Akses asisten AI pintar di sudut kanan atas untuk konsultasi pengelolaan uang, analisis pengeluaran, dan tanya jawab finansial otomatis.',
        category: 'AI Pintar',
        icon: Icons.auto_awesome_rounded,
        targetKey: _aiButtonKey,
      ),
    ];

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: Column(
            children: [
              // 1. MONZO TOP APP BAR
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: widget.onNavigateToSettings,
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                color: AppColors.monzoAvatarBg,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                userInitial,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${_getGreeting()}, ${userName.trim().isEmpty ? "KasKu" : userName.trim()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.monzoTextPrimary,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      children: [
                        IconButton(
                          onPressed: widget.onNavigateToTransactions,
                          icon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.monzoTeal,
                            size: 22,
                          ),
                          constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                          padding: EdgeInsets.zero,
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          key: _aiButtonKey,
                          onTap: widget.onNavigateToAiChat,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.monzoTealLight,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.monzoTeal.withOpacity(0.35),
                              ),
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              color: AppColors.monzoTeal,
                              size: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => showAddTransactionSheet(context),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: AppColors.monzoTeal,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 2. SCROLLABLE CONTENT
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                  children: [
                    // CARD STACK
                    SizedBox(
                      key: _cardStackKey,
                      height: 242,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          if (cardStack.length > 1)
                            Positioned(
                              top: 4,
                              left: 0,
                              right: 0,
                              child: Transform.scale(
                                scale: 0.94,
                                child: Opacity(
                                  opacity: 0.94,
                                  child: _MonzoBackCard(
                                    card: cardStack[1],
                                    onTap: () => _cycleCardToBack(cardStack.length),
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            top: 38 + _dragOffsetY,
                            left: 0,
                            right: 0,
                            child: GestureDetector(
                              onVerticalDragUpdate: cardStack.length > 1
                                  ? (details) {
                                      setState(() {
                                        _dragOffsetY = (_dragOffsetY + details.delta.dy * 0.75)
                                            .clamp(0.0, 100.0);
                                      });
                                    }
                                  : null,
                              onVerticalDragEnd: cardStack.length > 1
                                  ? (_) {
                                      if (_dragOffsetY > 45.0) {
                                        _cycleCardToBack(cardStack.length);
                                      } else {
                                        setState(() => _dragOffsetY = 0.0);
                                      }
                                    }
                                  : null,
                              child: _MonzoPhysicalCard(
                                card: cardStack.first,
                                isBalanceVisible: _isBalanceVisible,
                                onToggleVisibility: () =>
                                    setState(() => _isBalanceVisible = !_isBalanceVisible),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: cardStack.length > 1
                          ? () => _cycleCardToBack(cardStack.length)
                          : null,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.layers_rounded, size: 13, color: AppColors.monzoTeal),
                          const SizedBox(width: 6),
                          Text(
                            cardStack.length > 1
                                ? 'Geser kartu ke bawah untuk ganti dompet (${cardStack.length} dompet)'
                                : 'Dompet Utama KasKu',
                            style: const TextStyle(
                              color: AppColors.monzoTeal,
                              fontWeight: FontWeight.w600,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ACTION PILLS ROW
                    Row(
                      key: _actionPillsKey,
                      children: [
                        GestureDetector(
                          onTap: () => showAddTransactionSheet(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            decoration: BoxDecoration(
                              color: AppColors.monzoCoral,
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.add_rounded, color: Colors.white, size: 15),
                                SizedBox(width: 5),
                                Text(
                                  'Catat Kas',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => showWalletManagerSheet(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            decoration: BoxDecoration(
                              color: AppColors.monzoSurface,
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(color: AppColors.monzoBorder),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.credit_card_rounded, color: AppColors.monzoTeal, size: 15),
                                SizedBox(width: 6),
                                Text(
                                  'Dompet',
                                  style: TextStyle(
                                    color: AppColors.monzoTextPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => showWalletManagerSheet(context),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.monzoSurface,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.monzoBorder),
                            ),
                            child: const Icon(
                              Icons.more_vert_rounded,
                              color: AppColors.monzoTextSecondary,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 7-DAY CASH FLOW CHART CARD
                    Container(
                      key: _cashFlowKey,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.monzoSurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.monzoBorder),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Grafik Arus Kas',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.monzoTextPrimary,
                                      fontSize: 16.5,
                                    ),
                                  ),
                                  Text(
                                    '7 Hari Terakhir',
                                    style: TextStyle(
                                      color: AppColors.monzoTextSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: weekNet >= 0
                                      ? AppColors.monzoIncomeContainer
                                      : AppColors.monzoCoralPillLight,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: (weekNet >= 0
                                            ? AppColors.monzoIncomeGreen
                                            : AppColors.monzoExpenseRed)
                                        .withOpacity(0.35),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      weekNet >= 0
                                          ? Icons.trending_up_rounded
                                          : Icons.trending_down_rounded,
                                      size: 13,
                                      color: weekNet >= 0
                                          ? AppColors.monzoIncomeGreen
                                          : AppColors.monzoExpenseRed,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      weekNet >= 0 ? 'Surplus' : 'Defisit',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11.5,
                                        color: weekNet >= 0
                                            ? AppColors.monzoIncomeGreen
                                            : AppColors.monzoExpenseRed,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Masuk: +${formatRupiah(weekIncome, withPrefix: false)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.monzoIncomeGreen,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Keluar: -${formatRupiah(weekExpense, withPrefix: false)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.monzoExpenseRed,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${weekNet >= 0 ? '+' : ''}${formatRupiah(weekNet)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: weekNet >= 0
                                      ? AppColors.monzoIncomeGreen
                                      : AppColors.monzoExpenseRed,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 135,
                            child: _HomeCashFlowBarChart(
                              data: weeklyData,
                              selectedIndex: _selectedBarIndex,
                              onBarSelected: (idx) => setState(() {
                                _selectedBarIndex = _selectedBarIndex == idx ? -1 : idx;
                              }),
                            ),
                          ),
                          if (_selectedBarIndex >= 0 && _selectedBarIndex < weeklyData.length) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F7F4),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFDCE6DF)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${weeklyData[_selectedBarIndex].label}:',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.monzoTextPrimary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    '+${formatRupiah(weeklyData[_selectedBarIndex].income, withPrefix: false)} / -${formatRupiah(weeklyData[_selectedBarIndex].expense, withPrefix: false)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.monzoTextPrimary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  _LegendDot(color: AppColors.monzoIncomeGreen, label: 'Pemasukan'),
                                  SizedBox(width: 12),
                                  _LegendDot(color: AppColors.monzoExpenseRed, label: 'Pengeluaran'),
                                ],
                              ),
                              Text(
                                'Ketuk bar untuk rincian',
                                style: TextStyle(
                                  color: AppColors.monzoTextTertiary,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // RECENT ACTIVITY CARD
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.monzoSurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.monzoBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Aktivitas Terbaru',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: AppColors.monzoTextPrimary,
                                ),
                              ),
                              GestureDetector(
                                onTap: widget.onNavigateToTransactions,
                                child: const Text(
                                  'Lihat Semua',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12.5,
                                    color: AppColors.monzoTeal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (recentTransactions.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: Text(
                                  'Belum ada transaksi. Ketuk "Catat Kas" untuk memulai!',
                                  style: TextStyle(
                                    color: AppColors.monzoTextSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: recentTransactions.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(color: AppColors.monzoBorder, height: 18),
                              itemBuilder: (context, index) {
                                final tx = recentTransactions[index];
                                final isExp = tx.type == TransactionType.expense;
                                final catColor = Color(tx.categoryColor);
                                final dStr = DateFormat('dd MMM, HH:mm', 'id_ID')
                                    .format(DateTime.fromMillisecondsSinceEpoch(tx.date));

                                return InkWell(
                                  onTap: () => widget.onTransactionClick(tx.id),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: catColor.withOpacity(0.14),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          mapIconName(tx.categoryIcon),
                                          color: catColor,
                                          size: 20,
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
                                                fontSize: 14,
                                                color: AppColors.monzoTextPrimary,
                                              ),
                                            ),
                                            Text(
                                              '${tx.accountName} • $dStr',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.monzoTextSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '${isExp ? '-' : '+'}${formatRupiah(tx.amount)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                          color: isExp
                                              ? AppColors.monzoExpenseRed
                                              : AppColors.monzoIncomeGreen,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!userPrefs.isTutorialCompleted && userPrefs.isOnboardingCompleted)
          FeatureTutorialOverlay(
            steps: tutorialSteps,
            currentStepIndex: _tutorialStepIndex,
            onNext: () => setState(() => _tutorialStepIndex++),
            onBack: () => setState(() => _tutorialStepIndex--),
            onSkip: () => userPrefs.setTutorialCompleted(true),
            onFinish: () => userPrefs.setTutorialCompleted(true),
          ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: AppColors.monzoTextSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _MonzoBackCard extends StatelessWidget {
  final _CardStackItem card;
  final VoidCallback onTap;

  const _MonzoBackCard({required this.card, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 195,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: card.cardColor,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF142232).withOpacity(0.20),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(card.branding.icon, color: Colors.white.withOpacity(0.95), size: 16),
                const SizedBox(width: 8),
                Text(
                  card.isCumulative ? 'Total Saldo KasKu' : card.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
            Text(
              formatRupiah(card.balance, withPrefix: false),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white.withOpacity(0.95),
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonzoPhysicalCard extends StatelessWidget {
  final _CardStackItem card;
  final bool isBalanceVisible;
  final VoidCallback onToggleVisibility;

  const _MonzoPhysicalCard({
    required this.card,
    required this.isBalanceVisible,
    required this.onToggleVisibility,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 195,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: card.isCumulative ? null : card.cardColor,
        gradient: card.isCumulative ? AppColors.monzoCoralGradient : null,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: (card.isCumulative ? AppColors.monzoTeal : const Color(0xFF0F172A))
                .withOpacity(0.26),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 24,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF3D58D), Color(0xFFD4AF37)],
                      ),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.wifi_rounded, color: Colors.white.withOpacity(0.85), size: 18),
                ],
              ),
              const Text(
                'KasKu',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  fontSize: 24,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isBalanceVisible
                        ? formatRupiah(card.balance)
                        : '${CurrencyConfig.instance.getSymbol()}••••••',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontSize: 21,
                    ),
                  ),
                  IconButton(
                    onPressed: onToggleVisibility,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    icon: Icon(
                      isBalanceVisible ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                      color: Colors.white.withOpacity(0.85),
                      size: 17,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '••••  ••••  ••••  ••••',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                  color: Colors.white.withOpacity(0.95),
                  letterSpacing: 2,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  card.cardholderName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.2,
                    fontSize: 13,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(card.branding.icon, size: 12, color: Colors.white),
                    const SizedBox(width: 5),
                    Text(
                      card.branding.badgeLabel,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomeCashFlowBarChart extends StatelessWidget {
  final List<CashFlowBarData> data;
  final int selectedIndex;
  final ValueChanged<int> onBarSelected;

  const _HomeCashFlowBarChart({
    required this.data,
    required this.selectedIndex,
    required this.onBarSelected,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = data.fold<double>(
      1.0,
      (m, d) => math.max(m, math.max(d.income, d.expense)),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(data.length, (i) {
        final item = data[i];
        final isSelected = i == selectedIndex;
        final incFrac = (item.income / maxVal).clamp(0.0, 1.0);
        final expFrac = (item.expense / maxVal).clamp(0.0, 1.0);

        return Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onBarSelected(i),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.monzoTealLight.withOpacity(0.6)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          width: 8,
                          height: math.max(4, 92 * incFrac),
                          decoration: BoxDecoration(
                            color: AppColors.monzoIncomeGreen,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Container(
                          width: 8,
                          height: math.max(4, 92 * expFrac),
                          decoration: BoxDecoration(
                            color: AppColors.monzoExpenseRed,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected
                          ? AppColors.monzoTeal
                          : AppColors.monzoTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
