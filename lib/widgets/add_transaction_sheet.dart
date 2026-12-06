import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/currency_config.dart';
import '../core/utils/icon_mapper.dart';
import '../core/utils/validators.dart';
import '../data/preferences/ai_preferences.dart';
import '../data/remote/ai_service.dart';
import '../controllers/kasku_controller.dart';
import '../models/transaction_models.dart';
import 'apple_components.dart';
import 'top_notif.dart';

enum EntryMode {
  manual('Manual'),
  aiQuick('AI Cepat');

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
    backgroundColor: Colors.transparent,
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
  final _formKey = GlobalKey<FormState>();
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
      KasKuController repo, AiService aiService, AiPreferences aiPrefs) async {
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
        'Diekstrak KasKu AI',
        'Periksa nominal & kategori lalu ketuk SIMPAN.',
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

  Future<void> _saveTransaction(KasKuController repo) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      return;
    }
    final rawAmount = parseAmountInput(
      _amountController.text,
      currencyCode: CurrencyConfig.instance.currentCurrency,
    );

    if (rawAmount <= 0) {
      TopNotif.showWarning(
        'Nominal Belum Diisi',
        'Masukkan nominal transaksi lebih dari 0.',
      );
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

    // Keterangan opsional: otomatis pakai nama kategori bila kosong
    final typedTitle = _titleController.text.trim();
    final title = typedTitle.isEmpty ? cat.name : typedTitle;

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
    final repo = Get.find<KasKuController>();
    final aiService = Get.find<AiService>();
    final aiPrefs = Get.find<AiPreferences>();

    return Obx(() {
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

    final isExpense = _inputType == TransactionType.expense;
    final amountAccent =
        isExpense ? AppColors.monzoTextPrimary : AppColors.monzoIncomeGreen;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Container(
        margin: const EdgeInsets.only(top: 48),
        decoration: const ShapeDecoration(
          color: AppColors.monzoBackground,
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(72)),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
                  child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppColors.monzoCardBorder,
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              ),

              // Copilot Sheet Header
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Catat Transaksi',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: AppColors.monzoTextPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  if (widget.onOpenScanner != null) ...[
                    PressableScale(
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onOpenScanner!.call();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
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
                    const SizedBox(width: 8),
                  ],
                  PressableScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: AppColors.monzoSurface,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded,
                          size: 18, color: AppColors.monzoTextSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Mode Switcher
              AppleSegmentedControl<EntryMode>(
                items: EntryMode.values,
                selectedItem: _entryMode,
                onItemSelected: (mode) => setState(() => _entryMode = mode),
                labelProvider: (m) => m.label,
              ),
              const SizedBox(height: 16),

              if (_entryMode == EntryMode.aiQuick) ...[
                AppleCard(
                  cornerRadius: 24,
                  borderColor: AppColors.copilotBlueBorder,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: ShapeDecoration(
                              color: AppColors.copilotBlueSoft,
                              shape: AppColors.squircle(10),
                            ),
                            child: const Icon(Icons.auto_awesome_rounded,
                                color: AppColors.copilotBlue, size: 17),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Catat Cepat dengan AI',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: AppColors.monzoTextPrimary,
                                  ),
                                ),
                                Text(
                                  'Tulis santai, AI otomatis isi nominal & kategori',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.monzoTextTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.monzoBackground,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: TextField(
                          controller: _nlController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText:
                                'cth: "Beli kopi kenangan 28rb" atau "Gaji bulan ini 5 juta"',
                            hintStyle: TextStyle(
                                fontSize: 13, color: AppColors.monzoTextTertiary),
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.all(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: CopilotSoftButton(
                          label: _isAiParsing
                              ? 'MENGANALISIS...'
                              : 'EKSTRAK TRANSAKSI',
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
                // COPILOT HERO AMOUNT CARD
                AppleCard(
                  cornerRadius: 24,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                  child: Column(
                    children: [
                      // Inline Expense / Income Pill Switch
                      Row(
                        children: [
                          Expanded(
                            child: _TypePill(
                              label: 'Pengeluaran',
                              icon: Icons.south_west_rounded,
                              selected: isExpense,
                              activeColor: AppColors.monzoExpenseRed,
                              activeBg: AppColors.monzoCoralPillLight,
                              onTap: () => setState(
                                  () => _inputType = TransactionType.expense),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _TypePill(
                              label: 'Pemasukan',
                              icon: Icons.north_east_rounded,
                              selected: !isExpense,
                              activeColor: AppColors.monzoIncomeGreen,
                              activeBg: AppColors.monzoIncomeContainer,
                              onTap: () => setState(
                                  () => _inputType = TransactionType.income),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Giant Centered Tabular Amount Input (Form + TextFormField)
                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  CurrencyConfig.instance.getSymbol().trim(),
                                  style: AppTheme.monoAmount(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.monzoTextTertiary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IntrinsicWidth(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(minWidth: 90),
                                    child: TextFormField(
                                      controller: _amountController,
                                      keyboardType: const TextInputType.numberWithOptions(
                                          decimal: true),
                                      textAlign: TextAlign.center,
                                      validator: (v) => Validators.positiveAmount(
                                        v,
                                        fieldName: 'Nominal',
                                      ),
                                      style: AppTheme.monoAmount(
                                        fontSize: 34,
                                        fontWeight: FontWeight.w700,
                                        color: amountAccent,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: '0',
                                        hintStyle: AppTheme.monoAmount(
                                          fontSize: 34,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.monzoTextTertiary
                                              .withOpacity(0.45),
                                        ),
                                        filled: false,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Divider(height: 1, color: AppColors.monzoBorder),
                            const SizedBox(height: 10),
                            // Clean borderless merchant/note input
                            TextFormField(
                              controller: _titleController,
                              textCapitalization: TextCapitalization.sentences,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: AppColors.monzoTextPrimary,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Tambah keterangan (opsional, cth: Kopi)...',
                                hintStyle: TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.monzoTextTertiary,
                                ),
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(vertical: 4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // CATEGORY PICKER CARD
                const CopilotSectionHeader(title: 'Kategori'),
                const SizedBox(height: 8),
                SizedBox(
                  height: 42,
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
                              horizontal: 13, vertical: 9),
                          decoration: ShapeDecoration(
                            color: isSelected
                                ? catColor.withOpacity(0.14)
                                : AppColors.monzoSurface,
                            shape: AppColors.squircle(
                              14,
                              side: BorderSide(
                                color: isSelected
                                    ? catColor.withOpacity(0.6)
                                    : AppColors.monzoBorder,
                                width: isSelected ? 1.1 : 0.7,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(mapIconName(cat.iconName),
                                  size: 15, color: catColor),
                              const SizedBox(width: 7),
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

                // WALLET PICKER CARD
                const CopilotSectionHeader(title: 'Dompet / Rekening'),
                const SizedBox(height: 8),
                if (accounts.isEmpty)
                  const Text(
                    'Belum ada dompet. Silakan buat dompet terlebih dahulu.',
                    style:
                        TextStyle(fontSize: 12, color: AppColors.monzoExpenseRed),
                  )
                else
                  SizedBox(
                    height: 54,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: accounts.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        final acc = accounts[idx];
                        final isSelected = acc.id == _selectedAccountId;
                        return PressableScale(
                          onTap: () =>
                              setState(() => _selectedAccountId = acc.id),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            curve: EmilCurves.easeOut,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: ShapeDecoration(
                              color: isSelected
                                  ? AppColors.copilotBlueSoft
                                  : AppColors.monzoSurface,
                              shape: AppColors.squircle(
                                15,
                                side: BorderSide(
                                  color: isSelected
                                      ? AppColors.copilotBlue
                                      : AppColors.monzoBorder,
                                  width: isSelected ? 1.2 : 0.7,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  mapIconName(acc.iconName),
                                  size: 16,
                                  color: isSelected
                                      ? AppColors.copilotBlue
                                      : AppColors.monzoTextSecondary,
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      acc.name,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? AppColors.copilotBlueTop
                                            : AppColors.monzoTextPrimary,
                                      ),
                                    ),
                                    Text(
                                      formatRupiah(acc.balance),
                                      style: AppTheme.monoAmount(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w500,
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
                const SizedBox(height: 22),

                // Dual Copilot Soft-Pill Footer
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
                      flex: 2,
                      child: CopilotSoftButton(
                        label: 'SIMPAN TRANSAKSI',
                        icon: Icons.check_rounded,
                        isSolid: true,
                        customColor: isExpense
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
              ),
              const IosKeyboardDoneBar(),
            ],
          ),
        ),
      ),
    );
    });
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
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? activeBg : AppColors.monzoElevated,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected ? activeColor.withOpacity(0.45) : Colors.transparent,
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 15,
                color: selected ? activeColor : AppColors.monzoTextSecondary),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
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
