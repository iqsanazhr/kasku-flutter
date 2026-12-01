import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../data/preferences/user_preferences.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';

class _WalletOption {
  final String code;
  final String label;
  final IconData icon;
  final String defaultName;

  const _WalletOption(this.code, this.label, this.icon, this.defaultName);
}

class OnboardingDialog extends StatefulWidget {
  final VoidCallback onCompleted;

  const OnboardingDialog({
    super.key,
    required this.onCompleted,
  });

  @override
  State<OnboardingDialog> createState() => _OnboardingDialogState();
}

class _OnboardingDialogState extends State<OnboardingDialog> {
  final _nameController = TextEditingController();
  final _walletNameController = TextEditingController(text: 'Uang Tunai (Cash)');
  final _balanceController = TextEditingController();
  String _selectedWalletType = 'CASH';
  bool _isSubmitting = false;

  static const List<_WalletOption> _options = [
    _WalletOption('CASH', 'Tunai', Icons.payments_rounded, 'Uang Tunai (Cash)'),
    _WalletOption('BANK', 'Bank', Icons.account_balance_rounded, 'Rekening Bank (BCA)'),
    _WalletOption('E_WALLET', 'E-Wallet', Icons.account_balance_wallet_rounded, 'E-Wallet (GoPay/DANA)'),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _walletNameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final userPrefs = context.read<UserPreferences>();
    final repo = context.read<KasKuRepository>();

    final finalName = _nameController.text.trim().isEmpty
        ? 'Pengguna KasKu'
        : _nameController.text.trim();
    await userPrefs.saveUserName(finalName);

    final cleanedBal = _balanceController.text
        .replaceAll('.', '')
        .replaceAll(',', '')
        .trim();
    final rawBalance = double.tryParse(cleanedBal) ?? 0.0;
    final finalWalletName = _walletNameController.text.trim().isEmpty
        ? 'Uang Tunai'
        : _walletNameController.text.trim();

    final iconName = switch (_selectedWalletType) {
      'BANK' => 'account_balance',
      'E_WALLET' => 'account_balance_wallet',
      _ => 'wallet',
    };

    await repo.addAccount(AccountModel(
      name: finalWalletName,
      type: _selectedWalletType,
      balance: rawBalance,
      iconName: iconName,
    ));

    await userPrefs.setOnboardingCompleted(true);
    if (mounted) {
      widget.onCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Material(
        color: const Color(0x66081420),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.monzoSurface,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: AppColors.monzoBorder),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.25),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: const BoxDecoration(
                          color: AppColors.monzoCoralPillLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.wallet_rounded,
                          color: AppColors.monzoCoral,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Selamat Datang di KasKu',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.monzoTextPrimary,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Siapkan profil dan dompet pertamamu untuk mulai mengelola keuangan secara cerdas.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.monzoTextSecondary,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Nama Panggilan',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.monzoTextPrimary,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              hintText: 'cth: Budi / Alex',
                              hintStyle: const TextStyle(
                                color: AppColors.monzoTextTertiary,
                                fontSize: 13.5,
                              ),
                              prefixIcon: const Icon(
                                Icons.person_rounded,
                                color: AppColors.monzoTeal,
                                size: 19,
                              ),
                              filled: true,
                              fillColor: AppColors.monzoSurface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: AppColors.monzoBorder),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: AppColors.monzoBorder),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: AppColors.monzoTeal),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Dompet Pertama & Saldo Awal',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.monzoTextPrimary,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: _options.map((opt) {
                              final selected = _selectedWalletType == opt.code;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _selectedWalletType = opt.code;
                                        _walletNameController.text = opt.defaultName;
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppColors.monzoTealLight
                                            : AppColors.monzoElevated,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.monzoTeal
                                              : Colors.transparent,
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Column(
                                        children: [
                                          Icon(
                                            opt.icon,
                                            size: 18,
                                            color: selected
                                                ? AppColors.monzoTeal
                                                : AppColors.monzoTextSecondary,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            opt.label,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                              color: selected
                                                  ? AppColors.monzoTeal
                                                  : AppColors.monzoTextSecondary,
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
                          const SizedBox(height: 10),
                          TextField(
                            controller: _walletNameController,
                            decoration: InputDecoration(
                              labelText: 'Nama Dompet',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _balanceController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Saldo Awal (Rp)',
                              hintText: '0',
                              prefixText: 'Rp ',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _isSubmitting ? null : _submit,
                          icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                          label: const Text(
                            'Mulai Gunakan KasKu',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.monzoTeal,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
