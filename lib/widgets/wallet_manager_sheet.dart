import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/currency_config.dart';
import '../core/utils/icon_mapper.dart';
import '../core/utils/validators.dart';
import '../controllers/kasku_controller.dart';
import '../models/transaction_models.dart';
import 'apple_components.dart';
import 'top_notif.dart';

enum WalletTypeOption {
  eWallet('E-Wallet', 'E_WALLET', Icons.account_balance_wallet_rounded, Color(0xFF145B7A)),
  bank('Bank', 'BANK', Icons.account_balance_rounded, Color(0xFF162F56)),
  cash('Tunai', 'CASH', Icons.payments_rounded, Color(0xFF437CEF));

  final String label;
  final String code;
  final IconData icon;
  final Color badgeColor;
  const WalletTypeOption(this.label, this.code, this.icon, this.badgeColor);

  static WalletTypeOption fromCode(String code) {
    return WalletTypeOption.values.firstWhere(
      (e) => e.code.toUpperCase() == code.toUpperCase(),
      orElse: () => WalletTypeOption.eWallet,
    );
  }
}

Future<void> showWalletManagerSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const WalletManagerSheet(),
  );
}

class WalletManagerSheet extends StatefulWidget {
  const WalletManagerSheet({super.key});

  @override
  State<WalletManagerSheet> createState() => _WalletManagerSheetState();
}

class _WalletManagerSheetState extends State<WalletManagerSheet> {
  final _formKey = GlobalKey<FormState>();
  bool _isAddingNew = false;
  AccountModel? _editingAccount;
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  WalletTypeOption _selectedType = WalletTypeOption.eWallet;

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _resetForm() {
    setState(() {
      _isAddingNew = false;
      _editingAccount = null;
      _nameController.clear();
      _balanceController.clear();
      _selectedType = WalletTypeOption.eWallet;
    });
  }

  void _startEdit(AccountModel acc) {
    setState(() {
      _editingAccount = acc;
      _isAddingNew = true;
      _nameController.text = acc.name;
      final converted = CurrencyConfig.instance.convertFromIdr(acc.balance);
      final code = CurrencyConfig.instance.currentCurrency;
      _balanceController.text = (code == 'IDR' || code == 'JPY')
          ? converted.round().toString()
          : converted.toStringAsFixed(2);
      _selectedType = WalletTypeOption.fromCode(acc.type);
    });
  }

  Future<void> _saveAccount(KasKuController repo) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      return;
    }
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      TopNotif.showWarning('Nama Kosong', 'Masukkan nama dompet terlebih dahulu.');
      return;
    }
    final rawVal = parseAmountInput(
      _balanceController.text,
      currencyCode: CurrencyConfig.instance.currentCurrency,
    );
    final balInIdr = CurrencyConfig.instance.convertToIdr(rawVal);
    final iconName = switch (_selectedType) {
      WalletTypeOption.bank => 'account_balance',
      WalletTypeOption.eWallet => 'account_balance_wallet',
      WalletTypeOption.cash => 'payments',
    };

    if (_editingAccount != null) {
      await repo.updateAccount(_editingAccount!.copyWith(
        name: name,
        type: _selectedType.code,
        balance: balInIdr,
        iconName: iconName,
      ));
      TopNotif.showSuccess('Dompet Diperbarui', 'Akun "$name" berhasil diperbarui.');
    } else {
      await repo.addAccount(AccountModel(
        name: name,
        type: _selectedType.code,
        balance: balInIdr,
        iconName: iconName,
      ));
      TopNotif.showSuccess('Dompet Ditambahkan', 'Akun "$name" siap digunakan.');
    }
    _resetForm();
  }

  @override
  Widget build(BuildContext context) {
    final repo = Get.find<KasKuController>();

    return Obx(() {
      final accounts = repo.accounts;
      final totalNetWorth = accounts.fold<double>(0.0, (s, a) => s + a.balance);

    return Container(
      margin: const EdgeInsets.only(top: 56),
      decoration: const ShapeDecoration(
        color: AppColors.monzoBackground,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(72)),
        ),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isAddingNew
                        ? (_editingAccount != null ? 'Edit Dompet' : 'Dompet Baru')
                        : 'Dompet & Rekening',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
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
                          size: 18, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (!_isAddingNew) ...[
                // HERO NET WORTH SUMMARY CARD
                AppleCard(
                  cornerRadius: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'TOTAL SALDO DOMPET',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.7,
                              color: AppColors.monzoTextTertiary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formatRupiah(totalNetWorth),
                            style: AppTheme.monoAmount(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.monzoTextPrimary,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.copilotBlueSoft,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          '${accounts.length} Akun',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.copilotBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (accounts.isEmpty)
                  const AppleCard(
                    cornerRadius: 22,
                    child: Center(
                      child: Text(
                        'Belum ada dompet. Tambahkan dompet pertamamu sekarang.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ),
                  )
                else
                  AppleCard(
                    cornerRadius: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: accounts.length,
                        separatorBuilder: (_, __) => const Divider(
                          color: AppColors.monzoBorder,
                          height: 18,
                        ),
                        itemBuilder: (context, index) {
                          final acc = accounts[index];
                          final opt = WalletTypeOption.fromCode(acc.type);
                          return Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: ShapeDecoration(
                                  color: opt.badgeColor.withOpacity(0.12),
                                  shape: AppColors.squircle(12),
                                ),
                                child: Icon(
                                  mapIconName(acc.iconName),
                                  color: opt.badgeColor,
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      acc.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      opt.label,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.monzoTextTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                formatRupiah(acc.balance),
                                style: AppTheme.monoAmount(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.monzoTextPrimary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              PressableScale(
                                onTap: () => _startEdit(acc),
                                child: const Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Icon(Icons.edit_outlined,
                                      size: 17, color: AppColors.textSecondary),
                                ),
                              ),
                              PressableScale(
                                onTap: () async {
                                  await repo.deleteAccount(acc);
                                  TopNotif.showInfo('Dompet Dihapus',
                                      'Akun "${acc.name}" dihapus.');
                                },
                                child: const Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Icon(Icons.delete_outline_rounded,
                                      size: 17, color: AppColors.expenseRed),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: CopilotSoftButton(
                    label: 'TAMBAH DOMPET BARU',
                    icon: Icons.add_rounded,
                    isSolid: true,
                    onTap: () {
                      _resetForm();
                      setState(() => _isAddingNew = true);
                    },
                  ),
                ),
              ] else ...[
                // COPILOT HERO WALLET FORM CARD
                AppleCard(
                  cornerRadius: 24,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      const Text(
                        'SALDO AWAL',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.7,
                          color: AppColors.monzoTextTertiary,
                        ),
                      ),
                      const SizedBox(height: 8),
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
                                    fontSize: 19,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.monzoTextTertiary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IntrinsicWidth(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(minWidth: 90),
                                    child: TextFormField(
                                      controller: _balanceController,
                                      keyboardType: const TextInputType.numberWithOptions(
                                          decimal: true),
                                      textAlign: TextAlign.center,
                                      validator: (v) => Validators.positiveAmount(
                                        v,
                                        fieldName: 'Saldo',
                                        allowZero: true,
                                      ),
                                      style: AppTheme.monoAmount(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.monzoTextPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: '0',
                                        hintStyle: AppTheme.monoAmount(
                                          fontSize: 32,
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
                            TextFormField(
                              controller: _nameController,
                              textAlign: TextAlign.center,
                              textCapitalization: TextCapitalization.words,
                              validator: (v) => Validators.requiredText(
                                v,
                                fieldName: 'Nama dompet',
                              ),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: AppColors.monzoTextPrimary,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Nama Dompet (cth: BCA / GoPay / Tunai)',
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
                const CopilotSectionHeader(title: 'Tipe Akun'),
                const SizedBox(height: 8),
                Row(
                  children: WalletTypeOption.values.map((opt) {
                    final selected = _selectedType == opt;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: PressableScale(
                          onTap: () => setState(() => _selectedType = opt),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            curve: EmilCurves.easeOut,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: ShapeDecoration(
                              color: selected
                                  ? AppColors.copilotBlueSoft
                                  : AppColors.monzoSurface,
                              shape: AppColors.squircle(
                                16,
                                side: BorderSide(
                                  color: selected
                                      ? AppColors.copilotBlue
                                      : AppColors.monzoBorder,
                                  width: selected ? 1.2 : 0.7,
                                ),
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  opt.icon,
                                  size: 20,
                                  color: selected
                                      ? AppColors.copilotBlue
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  opt.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: selected
                                        ? AppColors.copilotBlueTop
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: CopilotSoftButton(
                        label: 'BATAL',
                        isPrimary: false,
                        onTap: _resetForm,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: CopilotSoftButton(
                        label: 'SIMPAN DOMPET',
                        icon: Icons.check_rounded,
                        isSolid: true,
                        onTap: () => _saveAccount(repo),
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
