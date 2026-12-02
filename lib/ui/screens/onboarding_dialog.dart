import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../data/preferences/user_preferences.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';
import '../components/apple_components.dart';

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
        color: const Color(0x660C2036),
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
                  decoration: ShapeDecoration(
                    color: AppColors.monzoSurface,
                    shape: AppColors.squircle(
                      28,
                      side: const BorderSide(color: AppColors.monzoBorder, width: 0.7),
                    ),
                    shadows: AppColors.copilotCardShadow,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: const BoxDecoration(
                          color: AppColors.copilotBlueSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: AppColors.copilotBlue,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Selamat Datang di KasKu',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.monzoTextPrimary,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Siapkan profil dan dompet pertamamu untuk mulai mengelola keuangan secara cerdas.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.monzoTextSecondary,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CopilotSectionHeader(title: 'Nama Panggilan'),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              hintText: 'cth: Budi / Alex',
                              prefixIcon: Icon(
                                Icons.person_rounded,
                                color: AppColors.copilotBlue,
                                size: 19,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CopilotSectionHeader(title: 'Dompet Pertama & Saldo Awal'),
                          const SizedBox(height: 8),
                          Row(
                            children: _options.map((opt) {
                              final selected = _selectedWalletType == opt.code;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: PressableScale(
                                    onTap: () {
                                      setState(() {
                                        _selectedWalletType = opt.code;
                                        _walletNameController.text = opt.defaultName;
                                      });
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 160),
                                      curve: EmilCurves.easeOut,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppColors.copilotBlueSoft
                                            : AppColors.monzoElevated,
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
                                            size: 18,
                                            color: selected
                                                ? AppColors.copilotBlue
                                                : AppColors.monzoTextSecondary,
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
                            decoration: const InputDecoration(
                              labelText: 'Nama Dompet',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _balanceController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Saldo Awal (Rp)',
                              hintText: '0',
                              prefixText: 'Rp ',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: CopilotSoftButton(
                          label: 'MULAI GUNAKAN KASKU',
                          icon: Icons.arrow_forward_rounded,
                          isSolid: true,
                          onTap: _isSubmitting ? null : _submit,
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
