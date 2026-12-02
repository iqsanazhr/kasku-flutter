import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_config.dart';
import '../../data/preferences/user_preferences.dart';
import '../../data/repository/kasku_repository.dart';
import '../../providers/ai_insights_provider.dart';
import '../components/apple_components.dart';
import '../components/feature_tutorial_overlay.dart';

class AiInsightsScreen extends StatefulWidget {
  final VoidCallback onNavigateToAiChat;

  const AiInsightsScreen({
    super.key,
    required this.onNavigateToAiChat,
  });

  @override
  State<AiInsightsScreen> createState() => _AiInsightsScreenState();
}

class _AiInsightsScreenState extends State<AiInsightsScreen> {
  int _selectedBarIndex = -1;
  int _tutorialStepIndex = 0;

  final _chartKey = GlobalKey();
  final _categoryKey = GlobalKey();
  final _detailsKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<KasKuRepository>();
    final insights = context.watch<AiInsightsProvider>();
    final userPrefs = context.watch<UserPreferences>();
    context.watch<CurrencyConfig>();

    final period = insights.selectedPeriod;
    final chartData = period == ChartPeriod.weekly
        ? insights.getWeeklyData(repo.transactions)
        : insights.getMonthlyData(repo.transactions);

    final categorySpendings = insights.getCategorySpending();
    final totalIncome = chartData.fold<double>(0.0, (s, d) => s + d.income);
    final totalExpense = chartData.fold<double>(0.0, (s, d) => s + d.expense);
    final netCashFlow = totalIncome - totalExpense;

    final tutorialSteps = [
      TutorialStep(
        id: 'insights_chart',
        title: 'Grafik Tren Arus Kas',
        description:
            'Bandingkan pemasukan dan pengeluaran dalam tampilan Mingguan atau Bulanan. Ketuk batang grafik untuk rincian angka.',
        category: 'Grafik',
        icon: Icons.bar_chart_rounded,
        targetKey: _chartKey,
      ),
      TutorialStep(
        id: 'insights_details',
        title: 'Ringkasan 3 Pilar Arus Kas',
        description:
            'Pantau Pemasukan, Pengeluaran, dan Arus Kas Bersih dengan angka tabular yang presisi.',
        category: 'Ringkasan',
        icon: Icons.list_alt_rounded,
        targetKey: _detailsKey,
      ),
      TutorialStep(
        id: 'insights_category',
        title: 'Alokasi Pengeluaran per Kategori',
        description:
            'Lihat kategori mana yang paling banyak menyerap anggaranmu lengkap dengan persentase proporsinya.',
        category: 'Kategori',
        icon: Icons.pie_chart_rounded,
        targetKey: _categoryKey,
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Tren & Analisis',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                      PressableScale(
                        onTap: widget.onNavigateToAiChat,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.20),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(color: Colors.white.withOpacity(0.35)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.auto_awesome_rounded,
                                  color: Colors.white, size: 14),
                              SizedBox(width: 5),
                              Text(
                                'Tanya AI',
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
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 118),
                    children: [
                      // Translucent Period Switcher
                      AppleSegmentedControl<ChartPeriod>(
                        items: ChartPeriod.values,
                        selectedItem: period,
                        onItemSelected: (p) {
                          setState(() => _selectedBarIndex = -1);
                          insights.setChartPeriod(p);
                        },
                        labelProvider: (p) => p.label,
                      ),
                      const SizedBox(height: 14),

                      // CHART CARD
                      AppleCard(
                        key: _chartKey,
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
                                      '${netCashFlow >= 0 ? '+' : ''}${formatRupiah(netCashFlow)}',
                                      style: AppTheme.monoAmount(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.monzoTextPrimary,
                                      ),
                                    ),
                                    Text(
                                      period == ChartPeriod.weekly
                                          ? 'Arus kas bersih 7 hari terakhir'
                                          : 'Arus kas bersih 4 minggu terakhir',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.monzoTextTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: netCashFlow >= 0
                                        ? AppColors.monzoIncomeGreen
                                        : AppColors.monzoExpenseRed,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    netCashFlow >= 0 ? 'Surplus' : 'Defisit',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 150,
                              child: _InsightsBarChart(
                                data: chartData,
                                selectedIndex: _selectedBarIndex,
                                onBarSelected: (idx) => setState(() {
                                  _selectedBarIndex = _selectedBarIndex == idx ? -1 : idx;
                                }),
                              ),
                            ),
                            if (_selectedBarIndex >= 0 &&
                                _selectedBarIndex < chartData.length) ...[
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
                                      chartData[_selectedBarIndex].label,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12.5,
                                        color: AppColors.monzoTextPrimary,
                                      ),
                                    ),
                                    Text(
                                      '+${formatRupiah(chartData[_selectedBarIndex].income)} / -${formatRupiah(chartData[_selectedBarIndex].expense)}',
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
                      const SizedBox(height: 18),

                      // 3-PILLAR SUMMARY CARD
                      CopilotSectionHeader(title: 'Ringkasan ${period.label}'),
                      const SizedBox(height: 10),
                      AppleCard(
                        key: _detailsKey,
                        cornerRadius: 24,
                        child: Column(
                          children: [
                            _SummaryRow(
                              label: 'Total Pemasukan',
                              value: '+${formatRupiah(totalIncome)}',
                              color: AppColors.monzoIncomeGreen,
                            ),
                            const Divider(height: 22, color: AppColors.monzoBorder),
                            _SummaryRow(
                              label: 'Total Pengeluaran',
                              value: '-${formatRupiah(totalExpense)}',
                              color: AppColors.monzoExpenseRed,
                            ),
                            const Divider(height: 22, color: AppColors.monzoBorder),
                            _SummaryRow(
                              label: 'Arus Kas Bersih',
                              value:
                                  '${netCashFlow >= 0 ? '+' : ''}${formatRupiah(netCashFlow)}',
                              color: netCashFlow >= 0
                                  ? AppColors.monzoIncomeGreen
                                  : AppColors.monzoExpenseRed,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // CATEGORY BREAKDOWN CARD
                      const CopilotSectionHeader(title: 'Pengeluaran per Kategori'),
                      const SizedBox(height: 10),
                      AppleCard(
                        key: _categoryKey,
                        cornerRadius: 24,
                        child: categorySpendings.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 14),
                                child: Center(
                                  child: Text(
                                    'Belum ada pengeluaran pada periode ini.',
                                    style: TextStyle(
                                      color: AppColors.monzoTextSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              )
                            : Column(
                                children: categorySpendings.map((cat) {
                                  final barColor = cat.percentage >= 0.40
                                      ? AppColors.monzoExpenseRed
                                      : (cat.percentage >= 0.22
                                          ? AppColors.copilotAmber
                                          : AppColors.copilotBlue);
                                  final pct = (cat.percentage * 100).toStringAsFixed(1);
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                cat.categoryName,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 13,
                                                  color: AppColors.monzoTextPrimary,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${formatRupiah(cat.totalAmount)} ($pct%)',
                                              style: AppTheme.monoAmount(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.monzoTextSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 7),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(100),
                                          child: LinearProgressIndicator(
                                            value: cat.percentage.clamp(0.0, 1.0),
                                            minHeight: 7,
                                            backgroundColor: AppColors.monzoElevated,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(barColor),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!userPrefs.isTutorialInsightsCompleted)
            FeatureTutorialOverlay(
              steps: tutorialSteps,
              currentStepIndex: _tutorialStepIndex,
              onNext: () => setState(() => _tutorialStepIndex++),
              onBack: () => setState(() => _tutorialStepIndex--),
              onSkip: () => userPrefs.setTutorialInsightsCompleted(true),
              onFinish: () => userPrefs.setTutorialInsightsCompleted(true),
            ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.monzoTextSecondary,
          ),
        ),
        Text(
          value,
          style: AppTheme.monoAmount(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _InsightsBarChart extends StatelessWidget {
  final List<CashFlowBarData> data;
  final int selectedIndex;
  final ValueChanged<int> onBarSelected;

  const _InsightsBarChart({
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
                          width: 10,
                          height: math.max(4, 105 * incFrac),
                          decoration: BoxDecoration(
                            color: AppColors.monzoIncomeGreen,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 10,
                          height: math.max(4, 105 * expFrac),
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
                      fontSize: 11,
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
