import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_config.dart';
import '../../core/utils/icon_mapper.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';
import 'apple_components.dart';
import 'top_notif.dart';

enum WalletTypeOption {
  eWallet('E-Wallet', 'E_WALLET', Icons.account_balance_wallet_rounded),
  bank('Bank', 'BANK', Icons.account_balance_rounded),
  cash('Tunai', 'CASH', Icons.payments_rounded);

  final String label;
  final String code;
  final IconData icon;
  const WalletTypeOption(this.label, this.code, this.icon);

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
    backgroundColor: AppColors.pureWhiteSurface,
    shape: const ContinuousRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(68)),
    ),
    builder: (_) => const WalletManagerSheet(),
  );
}

class WalletManagerSheet extends StatefulWidget {
  const WalletManagerSheet({super.key});

  @override
  State<WalletManagerSheet> createState() => _WalletManagerSheetState();
}

class _WalletManagerSheetState extends State<WalletManagerSheet> {
  bool _isAddingNew = false;
  AccountModel? _editingAccount;
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController(text: '0');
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
      _balanceController.text = '0';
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

  Future<void> _saveAccount(KasKuRepository repo) async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      TopNotif.showWarning('Nama Kosong', 'Masukkan nama dompet terlebih dahulu.');
      return;
    }
    final rawVal = double.tryParse(
          _balanceController.text.replaceAll(',', '.').trim(),
        ) ??
        0.0;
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
    final repo = context.watch<KasKuRepository>();
    final accounts = repo.accounts;

    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 26,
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kelola Dompet & Akun',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${accounts.length} dompet terdaftar',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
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
                        size: 18, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!_isAddingNew) ...[
              if (accounts.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: ShapeDecoration(
                    color: AppColors.elevatedSurface,
                    shape: AppColors.squircle(18),
                  ),
                  child: const Text(
                    'Belum ada dompet. Tambahkan dompet pertamamu sekarang.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 290),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: accounts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final acc = accounts[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: ShapeDecoration(
                          color: AppColors.monzoBackground,
                          shape: AppColors.squircle(
                            18,
                            side: const BorderSide(
                                color: AppColors.subtleBorder, width: 0.7),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: ShapeDecoration(
                                color: AppColors.copilotBlueSoft,
                                shape: AppColors.squircle(12),
                              ),
                              child: Icon(
                                mapIconName(acc.iconName),
                                color: AppColors.copilotBlue,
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
                                    formatRupiah(acc.balance),
                                    style: AppTheme.monoAmount(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.copilotBlue,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PressableScale(
                              onTap: () => _startEdit(acc),
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(Icons.edit_outlined,
                                    size: 18, color: AppColors.textSecondary),
                              ),
                            ),
                            PressableScale(
                              onTap: () async {
                                await repo.deleteAccount(acc);
                                TopNotif.showInfo(
                                    'Dompet Dihapus', 'Akun "${acc.name}" dihapus.');
                              },
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(Icons.delete_outline_rounded,
                                    size: 18, color: AppColors.expenseRed),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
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
              Text(
                _editingAccount != null ? 'Edit Dompet' : 'Dompet Baru',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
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
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.copilotBlueSoft
                                : AppColors.elevatedSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? AppColors.copilotBlueBorder
                                  : Colors.transparent,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                opt.icon,
                                size: 19,
                                color: selected
                                    ? AppColors.copilotBlue
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                opt.label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: selected
                                      ? AppColors.copilotBlue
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
              const SizedBox(height: 14),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Dompet / Rekening',
                  hintText: 'cth: BCA / GoPay / Tunai',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _balanceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Saldo (${CurrencyConfig.instance.currentCurrency})',
                  prefixText: CurrencyConfig.instance.getSymbol(),
                ),
              ),
              const SizedBox(height: 18),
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
                    child: CopilotSoftButton(
                      label: 'SIMPAN',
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
    );
  }
}
