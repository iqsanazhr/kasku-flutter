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
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.pureWhiteSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => AddTransactionSheet(initialType: initialType),
  );
}

class AddTransactionSheet extends StatefulWidget {
  final TransactionType initialType;
  const AddTransactionSheet({super.key, this.initialType = TransactionType.expense});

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

  Future<void> _parseWithAi(KasKuRepository repo, AiService aiService, AiPreferences aiPrefs) async {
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

      final isIncomeCat = ['Gaji & Pendapatan', 'Investasi & Dividen', 'Freelance & Usaha']
          .any((c) => result.suggestedCategory.toLowerCase().contains(c.toLowerCase()));

      final nextType = isIncomeCat ? TransactionType.income : TransactionType.expense;
      final cats = repo.categories.where((c) => c.type == nextType).toList();
      final matchedCat = cats.where(
            (c) => c.name.toLowerCase().contains(result.suggestedCategory.toLowerCase()),
          ).firstOrNull ??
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
        'Periksa detail transaksi lalu tekan Simpan.',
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
    final rawAmount = double.tryParse(_amountController.text.replaceAll(',', '.').trim()) ?? 0.0;

    if (title.isEmpty || rawAmount <= 0) {
      TopNotif.showWarning('Data Belum Lengkap', 'Isi keterangan dan nominal lebih dari 0.');
      return;
    }

    final filteredCats = repo.categories.where((c) => c.type == _inputType).toList();
    final cat = filteredCats.where((c) => c.id == _selectedCategoryId).firstOrNull ??
        filteredCats.firstOrNull;
    final acc = repo.accounts.where((a) => a.id == _selectedAccountId).firstOrNull ??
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

    final filteredCategories = repo.categories.where((c) => c.type == _inputType).toList();
    if (_selectedCategoryId == null ||
        !filteredCategories.any((c) => c.id == _selectedCategoryId)) {
      _selectedCategoryId = filteredCategories.firstOrNull?.id;
    }

    final accounts = repo.accounts;
    if (_selectedAccountId == null || !accounts.any((a) => a.id == _selectedAccountId)) {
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
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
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
                    fontWeight: FontWeight.bold,
                    color: AppColors.monzoTextPrimary,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: AppColors.monzoTextSecondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AppleSegmentedControl<EntryMode>(
              items: EntryMode.values,
              selectedItem: _entryMode,
              onItemSelected: (mode) => setState(() => _entryMode = mode),
              labelProvider: (m) => m.label,
            ),
            const SizedBox(height: 16),
            if (_entryMode == EntryMode.aiQuick) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.monzoTealLight.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.monzoTealBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.auto_awesome_rounded, color: AppColors.monzoTeal, size: 17),
                        SizedBox(width: 6),
                        Text(
                          'Ketik transaksi dalam bahasa sehari-hari',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.monzoTealDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _nlController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Contoh: "Beli kopi kenangan 28rb" atau "Gaji bulan ini 5 juta"',
                        hintStyle: const TextStyle(fontSize: 13, color: AppColors.monzoTextSecondary),
                        filled: true,
                        fillColor: AppColors.monzoSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.monzoBorder),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: _isAiParsing ? null : () => _parseWithAi(repo, aiService, aiPrefs),
                        icon: _isAiParsing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: Text(
                          _isAiParsing ? 'Menganalisis...' : 'Ekstrak dengan KasKu AI',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.monzoTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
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
                      onTap: () => setState(() => _inputType = TransactionType.expense),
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
                      onTap: () => setState(() => _inputType = TransactionType.income),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Keterangan / Merchant',
                  hintText: 'cth: Makan Siang / Gaji',
                  filled: true,
                  fillColor: AppColors.monzoBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.monzoBorder),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Nominal (${CurrencyConfig.instance.currentCurrency})',
                  prefixText: CurrencyConfig.instance.getSymbol(),
                  filled: true,
                  fillColor: AppColors.monzoBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.monzoBorder),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Kategori',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.monzoTextPrimary,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: filteredCategories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final cat = filteredCategories[idx];
                    final isSelected = cat.id == _selectedCategoryId;
                    final catColor = Color(cat.colorHex);
                    return GestureDetector(
                      onTap: () => setState(() => _selectedCategoryId = cat.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? catColor.withOpacity(0.16) : AppColors.monzoElevated,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: isSelected ? catColor : Colors.transparent,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(mapIconName(cat.iconName), size: 15, color: catColor),
                            const SizedBox(width: 6),
                            Text(
                              cat.name,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? AppColors.monzoTextPrimary : AppColors.monzoTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Dompet / Rekening',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.monzoTextPrimary,
                ),
              ),
              const SizedBox(height: 8),
              if (accounts.isEmpty)
                const Text(
                  'Belum ada dompet. Silakan buat dompet terlebih dahulu.',
                  style: TextStyle(fontSize: 12, color: AppColors.monzoExpenseRed),
                )
              else
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: accounts.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final acc = accounts[idx];
                      final isSelected = acc.id == _selectedAccountId;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedAccountId = acc.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.monzoTealLight : AppColors.monzoElevated,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: isSelected ? AppColors.monzoTeal : Colors.transparent,
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                mapIconName(acc.iconName),
                                size: 15,
                                color: isSelected ? AppColors.monzoTeal : AppColors.monzoTextSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                acc.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected ? AppColors.monzoTealDark : AppColors.monzoTextSecondary,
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
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => _saveTransaction(repo),
                  icon: const Icon(Icons.check_circle_rounded, size: 19),
                  label: const Text(
                    'Simpan Transaksi',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _inputType == TransactionType.expense
                        ? AppColors.monzoCoral
                        : AppColors.monzoIncomeGreen,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? activeBg : AppColors.monzoElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? activeColor : Colors.transparent,
            width: 1.3,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: selected ? activeColor : AppColors.monzoTextSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: selected ? activeColor : AppColors.monzoTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
