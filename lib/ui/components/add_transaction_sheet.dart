import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_config.dart';
import '../../core/utils/icon_mapper.dart';
import '../../data/preferences/ai_preferences.dart';
import '../../data/remote/ai_service.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';
import 'apple_components.dart';
import 'top_notif.dart';

enum EntryMode {
  aiQuick('Catat Cepat AI'),
  manual('Input Manual');

  final String label;
  const EntryMode(this.label);
}

Future<void> showAddTransactionSheet(
  BuildContext context, {
  TransactionType initialType = TransactionType.expense,
  VoidCallback? onOpenScanner,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.pureWhiteSurface,
    shape: const ContinuousRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(68)),
    ),
    builder: (_) => AddTransactionSheet(
      initialType: initialType,
      onOpenScanner: onOpenScanner,
    ),
  );
}

class AddTransactionSheet extends StatefulWidget {
  final TransactionType initialType;
  final VoidCallback? onOpenScanner;

  const AddTransactionSheet({
    super.key,
    this.initialType = TransactionType.expense,
    this.onOpenScanner,
  });

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  EntryMode _entryMode = EntryMode.manual;
  late TransactionType _inputType;
  final _nlController = TextEditingController();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  bool _isAiParsing = false;

  int? _selectedCategoryId;
  int? _selectedAccountId;

  @override
  void initState() {
    super.initState();
    _inputType = widget.initialType;
  }

  @override
  void dispose() {
    _nlController.dispose();
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _parseWithAi(
      KasKuRepository repo, AiService aiService, AiPreferences aiPrefs) async {
    final text = _nlController.text.trim();
    if (text.isEmpty || _isAiParsing) return;

    setState(() => _isAiParsing = true);
    try {
      final result = await aiService.parseNaturalLanguageEntry(
        text: text,
        activeCurrency: CurrencyConfig.instance.currentCurrency,
        exchangeRatesContext: CurrencyConfig.instance.getRatesTableSummary(),
        provider: aiPrefs.aiProvider,
        geminiApiKey: aiPrefs.geminiApiKey,
        geminiModel: aiPrefs.geminiModel,
        lmStudioUrl: aiPrefs.lmStudioUrl,
        lmStudioModel: aiPrefs.lmStudioModel,
      );

      final isIncomeCat = [
        'Gaji & Pendapatan',
        'Investasi & Dividen',
        'Freelance & Usaha'
      ].any((c) =>
          result.suggestedCategory.toLowerCase().contains(c.toLowerCase()));

      final nextType =
          isIncomeCat ? TransactionType.income : TransactionType.expense;
      final cats = repo.categories.where((c) => c.type == nextType).toList();
      final matchedCat = cats
              .where((c) => c.name
                  .toLowerCase()
                  .contains(result.suggestedCategory.toLowerCase()))
              .firstOrNull ??
          cats.firstOrNull;

      setState(() {
        _inputType = nextType;
        _titleController.text = result.storeName;
        final code = CurrencyConfig.instance.currentCurrency;
        _amountController.text = (code == 'IDR' || code == 'JPY')
            ? result.totalAmount.round().toString()
            : result.totalAmount.toStringAsFixed(2);
        _selectedCategoryId = matchedCat?.id;
        _entryMode = EntryMode.manual;
      });

      TopNotif.showSuccess(
        'Berhasil Diekstrak AI',
        'Periksa detail transaksi lalu tekan SIMPAN.',
      );
    } catch (e) {
      TopNotif.showError(
        'Gagal Memproses AI',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _isAiParsing = false);
    }
  }

  Future<void> _saveTransaction(KasKuRepository repo) async {
    final title = _titleController.text.trim();
    final rawAmount =
        double.tryParse(_amountController.text.replaceAll(',', '.').trim()) ??
            0.0;

    if (title.isEmpty || rawAmount <= 0) {
      TopNotif.showWarning(
          'Data Belum Lengkap', 'Isi keterangan dan nominal lebih dari 0.');
      return;
    }

    final filteredCats =
        repo.categories.where((c) => c.type == _inputType).toList();
    final cat =
        filteredCats.where((c) => c.id == _selectedCategoryId).firstOrNull ??
            filteredCats.firstOrNull;
    final acc =
        repo.accounts.where((a) => a.id == _selectedAccountId).firstOrNull ??
            repo.accounts.firstOrNull;

    if (cat == null || acc == null) {
      TopNotif.showError(
        'Dompet / Kategori Kosong',
        'Pastikan Anda memiliki minimal 1 dompet aktif.',
      );
      return;
    }

    final amountInIdr = CurrencyConfig.instance.convertToIdr(rawAmount);

    await repo.addTransaction(TransactionModel(
      title: title,
      amount: amountInIdr,
      type: _inputType,
      categoryId: cat.id,
      categoryName: cat.name,
      categoryIcon: cat.iconName,
      categoryColor: cat.colorHex,
      accountId: acc.id,
      accountName: acc.name,
      date: DateTime.now().millisecondsSinceEpoch,
    ));

    if (mounted) {
      Navigator.of(context).pop();
      TopNotif.showSuccess(
        'Transaksi Tersimpan',
        '$title (${formatRupiah(amountInIdr)}) dicatat ke ${acc.name}.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<KasKuRepository>();
    final aiService = context.read<AiService>();
    final aiPrefs = context.read<AiPreferences>();

    final filteredCategories =
        repo.categories.where((c) => c.type == _inputType).toList();
    if (_selectedCategoryId == null ||
        !filteredCategories.any((c) => c.id == _selectedCategoryId)) {
      _selectedCategoryId = filteredCategories.firstOrNull?.id;
    }

    final accounts = repo.accounts;
    if (_selectedAccountId == null ||
        !accounts.any((a) => a.id == _selectedAccountId)) {
      _selectedAccountId = accounts.firstOrNull?.id;
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.monzoBorder,
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Catat Transaksi',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: AppColors.monzoTextPrimary,
                  ),
                ),
                Row(
                  children: [
                    if (widget.onOpenScanner != null)
                      PressableScale(
                        onTap: () {
                          Navigator.of(context).pop();
                          widget.onOpenScanner!.call();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.copilotBlueSoft,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                                color: AppColors.copilotBlueBorder, width: 0.8),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.document_scanner_rounded,
                                  size: 14, color: AppColors.copilotBlue),
                              SizedBox(width: 5),
                              Text(
                                'Scan Struk',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.copilotBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(width: 6),
                    PressableScale(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: AppColors.monzoElevated,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded,
                            size: 18, color: AppColors.monzoTextSecondary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppleSegmentedControl<EntryMode>(
              items: EntryMode.values,
              selectedItem: _entryMode,
              onItemSelected: (mode) => setState(() => _entryMode = mode),
              labelProvider: (m) => m.label,
            ),
            const SizedBox(height: 16),
            if (_entryMode == EntryMode.aiQuick) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: ShapeDecoration(
                  color: AppColors.copilotBlueSoft.withOpacity(0.65),
                  shape: AppColors.squircle(
                    20,
                    side: const BorderSide(
                        color: AppColors.copilotBlueBorder, width: 0.8),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.auto_awesome_rounded,
                            color: AppColors.copilotBlue, size: 17),
                        SizedBox(width: 6),
                        Text(
                          'Ketik dalam bahasa sehari-hari',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: AppColors.copilotBlueTop,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _nlController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText:
                            'Contoh: "Beli kopi kenangan 28rb" atau "Gaji bulan ini 5 juta"',
                        hintStyle: TextStyle(
                            fontSize: 13, color: AppColors.monzoTextTertiary),
                        fillColor: AppColors.monzoSurface,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: CopilotSoftButton(
                        label: _isAiParsing
                            ? 'MENGANALISIS...'
                            : 'EKSTRAK DENGAN KASKU AI',
                        icon: Icons.auto_awesome_rounded,
                        isSolid: true,
                        onTap: _isAiParsing
                            ? null
                            : () => _parseWithAi(repo, aiService, aiPrefs),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: _TypePill(
                      label: 'Pengeluaran',
                      icon: Icons.trending_down_rounded,
                      selected: _inputType == TransactionType.expense,
                      activeColor: AppColors.monzoExpenseRed,
                      activeBg: AppColors.monzoCoralPillLight,
                      onTap: () =>
                          setState(() => _inputType = TransactionType.expense),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TypePill(
                      label: 'Pemasukan',
                      icon: Icons.trending_up_rounded,
                      selected: _inputType == TransactionType.income,
                      activeColor: AppColors.monzoIncomeGreen,
                      activeBg: AppColors.monzoIncomeContainer,
                      onTap: () =>
                          setState(() => _inputType = TransactionType.income),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Keterangan / Merchant',
                  hintText: 'cth: Makan Siang / Gaji',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText:
                      'Nominal (${CurrencyConfig.instance.currentCurrency})',
                  prefixText: CurrencyConfig.instance.getSymbol(),
                ),
              ),
              const SizedBox(height: 16),
              const CopilotSectionHeader(title: 'Kategori'),
              const SizedBox(height: 8),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: filteredCategories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final cat = filteredCategories[idx];
                    final isSelected = cat.id == _selectedCategoryId;
                    final catColor = Color(cat.colorHex);
                    return PressableScale(
                      onTap: () => setState(() => _selectedCategoryId = cat.id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        curve: EmilCurves.easeOut,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? catColor.withOpacity(0.14)
                              : AppColors.monzoElevated,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: isSelected ? catColor : Colors.transparent,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(mapIconName(cat.iconName),
                                size: 14, color: catColor),
                            const SizedBox(width: 6),
                            Text(
                              cat.name,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.monzoTextPrimary
                                    : AppColors.monzoTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              const CopilotSectionHeader(title: 'Dompet / Rekening'),
              const SizedBox(height: 8),
              if (accounts.isEmpty)
                const Text(
                  'Belum ada dompet. Silakan buat dompet terlebih dahulu.',
                  style: TextStyle(fontSize: 12, color: AppColors.monzoExpenseRed),
                )
              else
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: accounts.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final acc = accounts[idx];
                      final isSelected = acc.id == _selectedAccountId;
                      return PressableScale(
                        onTap: () => setState(() => _selectedAccountId = acc.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          curve: EmilCurves.easeOut,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.copilotBlueSoft
                                : AppColors.monzoElevated,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.copilotBlueBorder
                                  : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                mapIconName(acc.iconName),
                                size: 14,
                                color: isSelected
                                    ? AppColors.copilotBlue
                                    : AppColors.monzoTextSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                acc.name,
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
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: CopilotSoftButton(
                      label: 'BATAL',
                      isPrimary: false,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CopilotSoftButton(
                      label: 'SIMPAN',
                      icon: Icons.check_rounded,
                      isSolid: true,
                      customColor: _inputType == TransactionType.expense
                          ? AppColors.copilotBlue
                          : AppColors.monzoIncomeGreen,
                      onTap: () => _saveTransaction(repo),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final Color activeBg;
  final VoidCallback onTap;

  const _TypePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.activeBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: EmilCurves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? activeBg : AppColors.monzoElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? activeColor.withOpacity(0.55) : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 16,
                color: selected ? activeColor : AppColors.monzoTextSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? activeColor : AppColors.monzoTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
