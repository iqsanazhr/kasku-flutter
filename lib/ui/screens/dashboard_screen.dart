import 'dart:math' as math;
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
import '../../providers/ai_insights_provider.dart';
import '../components/add_transaction_sheet.dart';
import '../components/apple_components.dart';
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
  final bool isLightSurface;
  final String title;
  final double balance;
  final String cardholderName;
  final _WalletBranding branding;
  final List<Color> gradientColors;

  const _CardStackItem({
    required this.id,
    required this.isCumulative,
    required this.isLightSurface,
    required this.title,
    required this.balance,
    required this.cardholderName,
    required this.branding,
    required this.gradientColors,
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

class _DashboardScreenState extends State<DashboardScreen> {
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

  (List<Color>, bool) _getCardStyle(AccountModel acc) {
    final upper = acc.name.toUpperCase();
    final typeUpper = acc.type.toUpperCase();
    // Set 1: Copilot Ceramic & Glass
    if (typeUpper == 'CASH' || upper.contains('TUNAI') || upper.contains('CASH')) {
      return ([const Color(0xFFEAF2FF), const Color(0xFFDCE9FE)], true);
    }
    if (typeUpper == 'E_WALLET' ||
        upper.contains('DANA') ||
        upper.contains('GOPAY') ||
        upper.contains('OVO')) {
      return ([const Color(0xFF145B7A), const Color(0xFF1E789E)], false);
    }
    if (typeUpper == 'BANK' ||
        upper.contains('BRI') ||
        upper.contains('BCA') ||
        upper.contains('BANK')) {
      return ([const Color(0xFF162F56), const Color(0xFF22457A)], false);
    }
    return ([const Color(0xFFEAF2FF), const Color(0xFFDCE9FE)], true);
  }

  List<_CardStackItem> _buildCardStack(
    List<AccountModel> accounts,
    double totalBalance,
    String userName,
  ) {
    final holder = (userName.trim().isEmpty ? 'PENGGUNA' : userName.trim()).toUpperCase();
    final cumulative = _CardStackItem(
      id: 'cumulative',
      isCumulative: true,
      isLightSurface: true,
      title: 'Total Saldo',
      balance: totalBalance,
      cardholderName: holder,
      branding: const _WalletBranding(
        'KUMULATIF',
        'TOTAL SALDO',
        Icons.account_balance_wallet_rounded,
      ),
      gradientColors: const [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
    );

    final accountCards = accounts.isEmpty
        ? [
            _CardStackItem(
              id: 'flex_default',
              isCumulative: false,
              isLightSurface: true,
              title: 'KasKu Tunai',
              balance: 0.0,
              cardholderName: holder,
              branding: const _WalletBranding('TUNAI', 'KASKU TUNAI', Icons.payments_rounded),
              gradientColors: const [Color(0xFFEAF2FF), Color(0xFFDCE9FE)],
            ),
          ]
        : accounts.map((acc) {
            final (colors, isLight) = _getCardStyle(acc);
            return _CardStackItem(
              id: 'account_${acc.id}',
              isCumulative: false,
              isLightSurface: isLight,
              title: acc.name,
              balance: acc.balance,
              cardholderName: holder,
              branding: _getWalletBranding(acc),
              gradientColors: colors,
            );
          }).toList();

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
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _isCycling = false);
    });
  }

  String _buildSmartAiInsight(double weekNet, List<CategorySpending> catSpendings) {
    if (catSpendings.isEmpty) {
      return 'Catat transaksi pertamamu atau pindai struk agar KasKu AI mulai menganalisis arus kasmu.';
    }
    final top = catSpendings.first;
    final pct = (top.percentage * 100).round();
    if (weekNet < 0) {
      return '${top.categoryName} menyerap $pct% pengeluaranmu. Tanya KasKu AI untuk strategi penyesuaian anggaran.';
    }
    return 'Arus kas 7 hari terakhir surplus! Pengeluaran terbesar ada di ${top.categoryName} ($pct%).';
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
    final categorySpendings = insights.getCategorySpending();

    final tutorialSteps = [
      TutorialStep(
        id: 'card_stack',
        title: 'Tumpukan Kartu & Saldo',
        description:
            'Pantau saldo kumulatif atau geser cepat ke bawah untuk beralih antar dompet. Ketuk ikon mata untuk menyembunyikan saldo.',
        category: 'Dompet',
        icon: Icons.credit_card_rounded,
        targetKey: _cardStackKey,
      ),
      TutorialStep(
        id: 'action_pills',
        title: 'Aksi Catat & Kelola Kas',
        description:
            "Tekan 'Catat Kas' untuk input manual / AI cepat, atau 'Kelola Dompet' untuk mengatur rekening bank dan e-wallet.",
        category: 'Transaksi',
        icon: Icons.add_rounded,
        targetKey: _actionPillsKey,
      ),
      TutorialStep(
        id: 'cash_flow',
        title: 'Grafik Arus Kas 7 Hari',
        description:
            'Visualisasi arus kas masuk vs keluar sepekan terakhir. Ketuk batang grafik untuk rincian angka harian.',
        category: 'Analisis',
        icon: Icons.trending_up_rounded,
        targetKey: _cashFlowKey,
      ),
      TutorialStep(
        id: 'ai_button',
        title: 'Asisten KasKu AI',
        description:
            'Akses asisten AI pintar untuk konsultasi keuangan, evaluasi pengeluaran, dan perintah catat otomatis.',
        category: 'AI Pintar',
        icon: Icons.auto_awesome_rounded,
        targetKey: _aiButtonKey,
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          // ATMOSPHERIC COPILOT BLUE FADE HEADER BACKDROP
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 290,
            child: Container(
              decoration: const BoxDecoration(
                gradient: AppColors.copilotAtmosphericHeader,
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // 1. COPILOT-STYLE TOP APP BAR ON BLUE FADE
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            PressableScale(
                              onTap: widget.onNavigateToSettings,
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.20),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.35),
                                    width: 1,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  userInitial,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                    fontSize: 15.5,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _getGreeting(),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white.withOpacity(0.82),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  Text(
                                    userName.trim().isEmpty ? 'KasKu' : userName.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                      fontSize: 16,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        children: [
                          PressableScale(
                            onTap: widget.onNavigateToTransactions,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.16),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.search_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          PressableScale(
                            key: _aiButtonKey,
                            onTap: widget.onNavigateToAiChat,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.22),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.40),
                                ),
                              ),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          PressableScale(
                            onTap: widget.onNavigateToScanner,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.document_scanner_rounded,
                                color: AppColors.copilotBlueTop,
                                size: 19,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 2. SCROLLABLE DASHBOARD CONTENT
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 118),
                    children: [
                      // FLOATING WALLET CARD STACK (Velocity + Damping aware)
                      SizedBox(
                        key: _cardStackKey,
                        height: 236,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            if (cardStack.length > 1)
                              Positioned(
                                top: 2,
                                left: 0,
                                right: 0,
                                child: Transform.scale(
                                  scale: 0.94,
                                  child: Opacity(
                                    opacity: 0.92,
                                    child: _CopilotBackCard(
                                      card: cardStack[1],
                                      onTap: () => _cycleCardToBack(cardStack.length),
                                    ),
                                  ),
                                ),
                              ),
                            AnimatedPositioned(
                              duration: Duration(milliseconds: _dragOffsetY == 0 ? 220 : 0),
                              curve: EmilCurves.iosDrawer,
                              top: 34 + _dragOffsetY,
                              left: 0,
                              right: 0,
                              child: GestureDetector(
                                onVerticalDragUpdate: cardStack.length > 1
                                    ? (details) {
                                        setState(() {
                                          // Emil damping at boundary when dragging upward
                                          final factor = details.delta.dy < 0 ? 0.25 : 0.78;
                                          _dragOffsetY = (_dragOffsetY + details.delta.dy * factor)
                                              .clamp(-14.0, 96.0);
                                        });
                                      }
                                    : null,
                                onVerticalDragEnd: cardStack.length > 1
                                    ? (details) {
                                        final vel = details.primaryVelocity ?? 0.0;
                                        // Momentum-based dismissal: flick velocity OR distance
                                        if (_dragOffsetY > 42.0 || vel > 350.0) {
                                          _cycleCardToBack(cardStack.length);
                                        } else {
                                          setState(() => _dragOffsetY = 0.0);
                                        }
                                      }
                                    : null,
                                child: _CopilotHeroWalletCard(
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
                      const SizedBox(height: 8),
                      PressableScale(
                        onTap: cardStack.length > 1
                            ? () => _cycleCardToBack(cardStack.length)
                            : null,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.layers_rounded,
                                size: 13, color: AppColors.copilotBlue),
                            const SizedBox(width: 6),
                            Text(
                              cardStack.length > 1
                                  ? 'Geser kartu ke bawah untuk ganti dompet (${cardStack.length} dompet)'
                                  : 'Dompet Utama KasKu',
                              style: const TextStyle(
                                color: AppColors.monzoTextSecondary,
                                fontWeight: FontWeight.w500,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // DUAL SOFT-PILL ACTIONS (Copilot DISMISS / APPROVE pill language)
                      Row(
                        key: _actionPillsKey,
                        children: [
                          Expanded(
                            child: PressableScale(
                              onTap: () => showWalletManagerSheet(context),
                              child: Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  color: AppColors.monzoElevated,
                                  borderRadius: BorderRadius.circular(100),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.account_balance_wallet_outlined,
                                        color: AppColors.monzoTextPrimary, size: 17),
                                    SizedBox(width: 7),
                                    Text(
                                      'DOMPET',
                                      style: TextStyle(
                                        color: AppColors.monzoTextPrimary,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.5,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PressableScale(
                              onTap: () => showAddTransactionSheet(context),
                              child: Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  color: AppColors.copilotBlueSoft,
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                      color: AppColors.copilotBlueBorder, width: 0.8),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_rounded,
                                        color: AppColors.copilotBlue, size: 18),
                                    SizedBox(width: 6),
                                    Text(
                                      'CATAT KAS',
                                      style: TextStyle(
                                        color: AppColors.copilotBlue,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.5,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // COPILOT-STYLE FLOATING AI INSIGHT PILL BANNER
                      AppleCard(
                        cornerRadius: 22,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        borderColor: AppColors.copilotBlueBorder,
                        onTap: widget.onNavigateToAiChat,
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: ShapeDecoration(
                                color: AppColors.copilotBlueSoft,
                                shape: AppColors.squircle(12),
                              ),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: AppColors.copilotBlue,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Saran KasKu AI',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.monzoTextPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _buildSmartAiInsight(weekNet, categorySpendings),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      color: AppColors.monzoTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.copilotBlue,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // COPILOT-STYLE CIRCULAR BUDGET / CATEGORY RINGS
                      CopilotSectionHeader(
                        title: 'Kategori Pengeluaran',
                        actionLabel: 'Analisis',
                        onActionTap: widget.onNavigateToInsights,
                      ),
                      const SizedBox(height: 10),
                      AppleCard(
                        cornerRadius: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                        child: categorySpendings.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Center(
                                  child: Text(
                                    'Ring kategori akan muncul otomatis setelah ada pengeluaran.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.monzoTextSecondary,
                                    ),
                                  ),
                                ),
                              )
                            : SizedBox(
                                height: 112,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: categorySpendings.length,
                                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                                  itemBuilder: (context, idx) {
                                    final cat = categorySpendings[idx];
                                    final ringColor = cat.percentage >= 0.40
                                        ? AppColors.monzoExpenseRed
                                        : (cat.percentage >= 0.22
                                            ? AppColors.copilotAmber
                                            : AppColors.monzoIncomeGreen);
                                    final catModel = repo.categories
                                        .where((c) => c.name == cat.categoryName)
                                        .firstOrNull;

                                    return PressableScale(
                                      onTap: widget.onNavigateToInsights,
                                      child: SizedBox(
                                        width: 74,
                                        child: Column(
                                          children: [
                                            SizedBox(
                                              width: 56,
                                              height: 56,
                                              child: CustomPaint(
                                                painter: _CircularRingPainter(
                                                  progress: cat.percentage.clamp(0.08, 1.0),
                                                  color: ringColor,
                                                ),
                                                child: Center(
                                                  child: Icon(
                                                    mapIconName(catModel?.iconName ?? 'receipt_long'),
                                                    size: 21,
                                                    color: AppColors.monzoTextPrimary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              formatRupiah(cat.totalAmount, withPrefix: false),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTheme.monoAmount(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.monzoTextPrimary,
                                              ),
                                            ),
                                            Text(
                                              cat.categoryName.split(' ').first,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                color: AppColors.monzoTextTertiary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                      ),
                      const SizedBox(height: 20),

                      // 7-DAY CASH FLOW CHART CARD
                      CopilotSectionHeader(
                        title: 'Arus Kas 7 Hari',
                        actionLabel: 'Detail Tren',
                        onActionTap: widget.onNavigateToInsights,
                      ),
                      const SizedBox(height: 10),
                      AppleCard(
                        key: _cashFlowKey,
                        cornerRadius: 24,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${weekNet >= 0 ? '+' : ''}${formatRupiah(weekNet)}',
                                      style: AppTheme.monoAmount(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.monzoTextPrimary,
                                      ),
                                    ),
                                    const Text(
                                      'Arus kas bersih 7 hari terakhir',
                                      style: TextStyle(
                                        color: AppColors.monzoTextTertiary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: weekNet >= 0
                                        ? AppColors.monzoIncomeGreen
                                        : AppColors.monzoExpenseRed,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    weekNet >= 0 ? 'Surplus' : 'Defisit',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Text(
                                  'Masuk +${formatRupiah(weekIncome, withPrefix: false)}',
                                  style: AppTheme.monoAmount(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.monzoIncomeGreen,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Text(
                                  'Keluar -${formatRupiah(weekExpense, withPrefix: false)}',
                                  style: AppTheme.monoAmount(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.monzoExpenseRed,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 132,
                              child: _HomeCashFlowBarChart(
                                data: weeklyData,
                                selectedIndex: _selectedBarIndex,
                                onBarSelected: (idx) => setState(() {
                                  _selectedBarIndex = _selectedBarIndex == idx ? -1 : idx;
                                }),
                              ),
                            ),
                            if (_selectedBarIndex >= 0 &&
                                _selectedBarIndex < weeklyData.length) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.monzoElevated,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      weeklyData[_selectedBarIndex].label,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.monzoTextPrimary,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      '+${formatRupiah(weeklyData[_selectedBarIndex].income, withPrefix: false)} / -${formatRupiah(weeklyData[_selectedBarIndex].expense, withPrefix: false)}',
                                      style: AppTheme.monoAmount(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.monzoTextPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // RECENT ACTIVITY CARD
                      CopilotSectionHeader(
                        title: 'Aktivitas Terbaru',
                        actionLabel: 'Lihat semua',
                        onActionTap: widget.onNavigateToTransactions,
                      ),
                      const SizedBox(height: 10),
                      AppleCard(
                        cornerRadius: 24,
                        child: recentTransactions.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: Text(
                                    'Belum ada transaksi. Ketuk "CATAT KAS" untuk memulai!',
                                    style: TextStyle(
                                      color: AppColors.monzoTextSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: recentTransactions.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(color: AppColors.monzoBorder, height: 20),
                                itemBuilder: (context, index) {
                                  final tx = recentTransactions[index];
                                  final isExp = tx.type == TransactionType.expense;
                                  final catColor = Color(tx.categoryColor);
                                  final dStr = DateFormat('dd MMM, HH:mm', 'id_ID')
                                      .format(DateTime.fromMillisecondsSinceEpoch(tx.date));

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
                                                '${tx.accountName} • $dStr',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppColors.monzoTextTertiary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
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
                                      ],
                                    ),
                                  );
                                },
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
      ),
    );
  }
}

class _CircularRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _CircularRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 4;
    const stroke = 4.2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFE8EEF7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

class _CopilotBackCard extends StatelessWidget {
  final _CardStackItem card;
  final VoidCallback onTap;

  const _CopilotBackCard({required this.card, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isLight = card.isLightSurface;
    final textColor = isLight ? AppColors.monzoTextPrimary : Colors.white;

    return PressableScale(
      onTap: onTap,
      child: Container(
        height: 192,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: ShapeDecoration(
          gradient: LinearGradient(
            colors: card.gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: AppColors.squircle(
            24,
            side: BorderSide(
              color: isLight
                  ? Colors.white.withOpacity(0.9)
                  : Colors.white.withOpacity(0.22),
              width: 1.0,
            ),
          ),
          shadows: const [
            BoxShadow(
              color: Color(0x18143352),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  card.branding.icon,
                  color: isLight ? AppColors.copilotBlueTop : Colors.white.withOpacity(0.9),
                  size: 15,
                ),
                const SizedBox(width: 8),
                Text(
                  card.isCumulative ? 'Total Saldo KasKu' : card.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: textColor,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            Text(
              formatRupiah(card.balance, withPrefix: false),
              style: AppTheme.monoAmount(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textColor.withOpacity(0.92),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CopilotHeroWalletCard extends StatelessWidget {
  final _CardStackItem card;
  final bool isBalanceVisible;
  final VoidCallback onToggleVisibility;

  const _CopilotHeroWalletCard({
    required this.card,
    required this.isBalanceVisible,
    required this.onToggleVisibility,
  });

  @override
  Widget build(BuildContext context) {
    final isLight = card.isLightSurface;

    return Container(
      height: 194,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          colors: card.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: AppColors.squircle(
          24,
          side: BorderSide(
            color: isLight
                ? (card.isCumulative ? AppColors.monzoBorder : Colors.white)
                : Colors.white.withOpacity(0.18),
            width: isLight ? 0.9 : 0.8,
          ),
        ),
        shadows: AppColors.copilotCardShadow,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isLight
                      ? (card.isCumulative ? AppColors.copilotBlueSoft : Colors.white)
                      : Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      card.branding.icon,
                      size: 13,
                      color: isLight ? AppColors.copilotBlue : Colors.white,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      card.isCumulative ? 'TOTAL SALDO' : card.branding.badgeLabel,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: isLight ? AppColors.copilotBlue : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'KasKu',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: isLight ? AppColors.copilotBlueTop : Colors.white,
                  fontSize: 18,
                  letterSpacing: -0.4,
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
                  Expanded(
                    child: Text(
                      isBalanceVisible
                          ? formatRupiah(card.balance)
                          : '${CurrencyConfig.instance.getSymbol()}••••••',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.monoAmount(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: isLight ? AppColors.monzoTextPrimary : Colors.white,
                      ),
                    ),
                  ),
                  PressableScale(
                    onTap: onToggleVisibility,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isLight
                            ? (card.isCumulative ? AppColors.monzoElevated : Colors.white.withOpacity(0.75))
                            : Colors.white.withOpacity(0.16),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isBalanceVisible
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded,
                        color: isLight
                            ? AppColors.monzoTextSecondary
                            : Colors.white.withOpacity(0.9),
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                card.isCumulative ? 'Akumulasi seluruh dompet aktif' : card.title,
                style: TextStyle(
                  fontSize: 12,
                  color: isLight
                      ? AppColors.monzoTextSecondary
                      : Colors.white.withOpacity(0.78),
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                card.cardholderName,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w600,
                  color: isLight
                      ? AppColors.monzoTextSecondary
                      : Colors.white.withOpacity(0.9),
                  letterSpacing: 1.0,
                  fontSize: 12,
                ),
              ),
              Text(
                '••••  ••••',
                style: TextStyle(
                  fontFamily: 'monospace',
                  color: isLight
                      ? AppColors.monzoTextTertiary
                      : Colors.white.withOpacity(0.72),
                  letterSpacing: 1.5,
                  fontSize: 12,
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
          child: PressableScale(
            pressedScale: 0.96,
            onTap: () => onBarSelected(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: EmilCurves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.copilotBlueSoft
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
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
                          height: math.max(4, 90 * incFrac),
                          decoration: BoxDecoration(
                            color: AppColors.monzoIncomeGreen,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Container(
                          width: 8,
                          height: math.max(4, 90 * expFrac),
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
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.copilotBlue
                          : AppColors.monzoTextTertiary,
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
