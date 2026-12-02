import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_config.dart';
import '../../data/preferences/user_preferences.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';
import '../components/apple_components.dart';

class _WalletOption {
  final String code;
  final String label;
  final IconData icon;
  final String defaultName;
  final List<Color> cardGradient;
  final bool isLightCard;
  final Color accentColor;

  const _WalletOption({
    required this.code,
    required this.label,
    required this.icon,
    required this.defaultName,
    required this.cardGradient,
    required this.isLightCard,
    required this.accentColor,
  });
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
  final _walletNameController =
      TextEditingController(text: 'Uang Tunai (Cash)');
  final _balanceController = TextEditingController();
  String _selectedWalletType = 'CASH';
  bool _isSubmitting = false;

  // Curated Set 1 (Copilot Ceramic & Glass) matching Dashboard Wallet Stack
  static const List<_WalletOption> _options = [
    _WalletOption(
      code: 'CASH',
      label: 'Tunai',
      icon: Icons.payments_rounded,
      defaultName: 'Uang Tunai (Cash)',
      cardGradient: [Color(0xFFEAF2FF), Color(0xFFDCE9FE)],
      isLightCard: true,
      accentColor: Color(0xFF437CEF),
    ),
    _WalletOption(
      code: 'BANK',
      label: 'Bank',
      icon: Icons.account_balance_rounded,
      defaultName: 'Rekening Bank (BCA)',
      cardGradient: [Color(0xFF162F56), Color(0xFF22457A)],
      isLightCard: false,
      accentColor: Color(0xFF162F56),
    ),
    _WalletOption(
      code: 'E_WALLET',
      label: 'E-Wallet',
      icon: Icons.account_balance_wallet_rounded,
      defaultName: 'E-Wallet (GoPay/DANA)',
      cardGradient: [Color(0xFF145B7A), Color(0xFF1E789E)],
      isLightCard: false,
      accentColor: Color(0xFF145B7A),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_refreshPreview);
    _walletNameController.addListener(_refreshPreview);
    _balanceController.addListener(_refreshPreview);
  }

  void _refreshPreview() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.removeListener(_refreshPreview);
    _walletNameController.removeListener(_refreshPreview);
    _balanceController.removeListener(_refreshPreview);
    _nameController.dispose();
    _walletNameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  _WalletOption get _activeOption =>
      _options.firstWhere((o) => o.code == _selectedWalletType,
          orElse: () => _options.first);

  double get _parsedBalance {
    final cleaned = _balanceController.text
        .replaceAll('.', '')
        .replaceAll(',', '')
        .trim();
    return double.tryParse(cleaned) ?? 0.0;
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

    final rawBalance = _parsedBalance;
    final finalWalletName = _walletNameController.text.trim().isEmpty
        ? _activeOption.defaultName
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
    final topPad = MediaQuery.of(context).padding.top;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final opt = _activeOption;
    final previewName = _nameController.text.trim().isEmpty
        ? 'NAMA KAMU'
        : _nameController.text.trim().toUpperCase();
    final previewWallet = _walletNameController.text.trim().isEmpty
        ? opt.defaultName
        : _walletNameController.text.trim();

    return Positioned.fill(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Material(
          color: AppColors.monzoBackground,
          child: Stack(
            children: [
              // Signature Copilot Money Atmospheric Blue Fade Header
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: topPad + 230,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.copilotAtmosphericHeader,
                  ),
                ),
              ),

              SafeArea(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => FocusScope.of(context).unfocus(),
                  child: Padding(
                    padding: EdgeInsets.only(bottom: bottomInset),
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 440),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Brand Welcome Header over Atmospheric Blue
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: ShapeDecoration(
                                        color: Colors.white.withOpacity(0.18),
                                        shape: AppColors.squircle(
                                          14,
                                          side: BorderSide(
                                            color:
                                                Colors.white.withOpacity(0.32),
                                            width: 1,
                                          ),
                                        ),
                                      ),
                                      child: const CustomPaint(
                                        painter: _OnboardingBrandBarsPainter(),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Selamat Datang di KasKu',
                                            style: TextStyle(
                                              fontSize: 19,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                              letterSpacing: -0.4,
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'Siapkan nama & dompet pertamamu',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: Color(0xE0FFFFFF),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 18),

                                // Live Interactive Ceramic & Glass Wallet Card Preview
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 240),
                                  curve: EmilCurves.iosDrawer,
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 18, 20, 18),
                                  decoration: ShapeDecoration(
                                    gradient: LinearGradient(
                                      colors: opt.cardGradient,
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    shape: AppColors.squircle(
                                      24,
                                      side: BorderSide(
                                        color: opt.isLightCard
                                            ? Colors.white.withOpacity(0.95)
                                            : Colors.white.withOpacity(0.16),
                                        width: opt.isLightCard ? 1.2 : 0.8,
                                      ),
                                    ),
                                    shadows: AppColors.copilotCardShadow,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(
                                              color: opt.isLightCard
                                                  ? Colors.white
                                                      .withOpacity(0.75)
                                                  : Colors.white
                                                      .withOpacity(0.16),
                                              borderRadius:
                                                  BorderRadius.circular(100),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  opt.icon,
                                                  size: 13,
                                                  color: opt.isLightCard
                                                      ? AppColors.copilotBlue
                                                      : Colors.white,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  opt.label.toUpperCase(),
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w600,
                                                    letterSpacing: 0.6,
                                                    color: opt.isLightCard
                                                        ? AppColors.copilotBlue
                                                        : Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            'KasKu',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -0.3,
                                              color: opt.isLightCard
                                                  ? AppColors.copilotBlueTop
                                                  : Colors.white
                                                      .withOpacity(0.92),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        formatRupiah(_parsedBalance),
                                        style: AppTheme.monoAmount(
                                          fontSize: 27,
                                          fontWeight: FontWeight.w600,
                                          color: opt.isLightCard
                                              ? AppColors.monzoTextPrimary
                                              : Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        previewWallet,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: opt.isLightCard
                                              ? AppColors.monzoTextSecondary
                                              : Colors.white.withOpacity(0.74),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              previewName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                letterSpacing: 1.2,
                                                color: opt.isLightCard
                                                    ? AppColors.monzoTextPrimary
                                                        .withOpacity(0.72)
                                                    : Colors.white
                                                        .withOpacity(0.84),
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '••••  ••••',
                                            style: TextStyle(
                                              fontSize: 12,
                                              letterSpacing: 1.5,
                                              color: opt.isLightCard
                                                  ? AppColors.monzoTextTertiary
                                                  : Colors.white
                                                      .withOpacity(0.55),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 20),

                                // Card 1: Profile Name (Copilot Squircle)
                                const CopilotSectionHeader(
                                    title: 'Profil Kamu'),
                                const SizedBox(height: 8),
                                AppleCard(
                                  cornerRadius: 22,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: ShapeDecoration(
                                          color: AppColors.copilotBlueSoft,
                                          shape: AppColors.squircle(12),
                                        ),
                                        child: const Icon(
                                          Icons.person_rounded,
                                          color: AppColors.copilotBlue,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: TextField(
                                          controller: _nameController,
                                          textCapitalization:
                                              TextCapitalization.words,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.monzoTextPrimary,
                                          ),
                                          decoration: const InputDecoration(
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            filled: false,
                                            isDense: true,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    vertical: 6),
                                            hintText:
                                                'Nama panggilanmu (cth: Budi)',
                                            hintStyle: TextStyle(
                                              color:
                                                  AppColors.monzoTextTertiary,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 18),

                                // Card 2: First Wallet & Hero Starting Balance
                                const CopilotSectionHeader(
                                    title: 'Dompet Pertama & Saldo Awal'),
                                const SizedBox(height: 8),
                                AppleCard(
                                  cornerRadius: 24,
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    children: [
                                      // Hero Saldo Awal Input
                                      const Text(
                                        'SALDO AWAL',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.8,
                                          color: AppColors.monzoTextTertiary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          const Text(
                                            'Rp',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  AppColors.monzoTextSecondary,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          IntrinsicWidth(
                                            child: TextField(
                                              controller: _balanceController,
                                              keyboardType:
                                                  TextInputType.number,
                                              textAlign: TextAlign.center,
                                              style: AppTheme.monoAmount(
                                                fontSize: 32,
                                                fontWeight: FontWeight.w600,
                                                color:
                                                    AppColors.monzoTextPrimary,
                                              ),
                                              decoration: const InputDecoration(
                                                border: InputBorder.none,
                                                enabledBorder: InputBorder.none,
                                                focusedBorder: InputBorder.none,
                                                filled: false,
                                                isDense: true,
                                                contentPadding: EdgeInsets.zero,
                                                hintText: '0',
                                                hintStyle: TextStyle(
                                                  color: AppColors
                                                      .monzoTextTertiary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),

                                      const SizedBox(height: 14),
                                      const Divider(
                                        height: 1,
                                        color: AppColors.monzoBorder,
                                      ),
                                      const SizedBox(height: 14),

                                      // 3 Squircle Wallet Type Selectors
                                      Row(
                                        children: _options.map((item) {
                                          final selected =
                                              _selectedWalletType == item.code;
                                          return Expanded(
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 4),
                                              child: PressableScale(
                                                onTap: () {
                                                  setState(() {
                                                    _selectedWalletType =
                                                        item.code;
                                                    _walletNameController.text =
                                                        item.defaultName;
                                                  });
                                                },
                                                child: AnimatedContainer(
                                                  duration: const Duration(
                                                      milliseconds: 160),
                                                  curve: EmilCurves.easeOut,
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 11),
                                                  decoration: ShapeDecoration(
                                                    color: selected
                                                        ? AppColors
                                                            .copilotBlueSoft
                                                        : AppColors
                                                            .monzoElevated,
                                                    shape: AppColors.squircle(
                                                      14,
                                                      side: BorderSide(
                                                        color: selected
                                                            ? AppColors
                                                                .copilotBlue
                                                            : Colors
                                                                .transparent,
                                                        width: 1.2,
                                                      ),
                                                    ),
                                                  ),
                                                  child: Column(
                                                    children: [
                                                      Icon(
                                                        item.icon,
                                                        size: 19,
                                                        color: selected
                                                            ? AppColors
                                                                .copilotBlue
                                                            : AppColors
                                                                .monzoTextSecondary,
                                                      ),
                                                      const SizedBox(height: 5),
                                                      Text(
                                                        item.label,
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight: selected
                                                              ? FontWeight.w600
                                                              : FontWeight.w500,
                                                          color: selected
                                                              ? AppColors
                                                                  .copilotBlue
                                                              : AppColors
                                                                  .monzoTextPrimary,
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

                                      const SizedBox(height: 12),

                                      // Inset Borderless Wallet Name Input
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 4),
                                        decoration: ShapeDecoration(
                                          color: AppColors.monzoElevated,
                                          shape: AppColors.squircle(14),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              opt.icon,
                                              size: 17,
                                              color: AppColors.copilotBlue,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: TextField(
                                                controller:
                                                    _walletNameController,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors
                                                      .monzoTextPrimary,
                                                ),
                                                decoration:
                                                    const InputDecoration(
                                                  border: InputBorder.none,
                                                  enabledBorder:
                                                      InputBorder.none,
                                                  focusedBorder:
                                                      InputBorder.none,
                                                  filled: false,
                                                  isDense: true,
                                                  contentPadding:
                                                      EdgeInsets.symmetric(
                                                          vertical: 10),
                                                  hintText: 'Nama Dompet',
                                                  hintStyle: TextStyle(
                                                    color: AppColors
                                                        .monzoTextTertiary,
                                                  ),
                                                ),
                                              ),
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
                        ),
                      ),
                    ),

                    const IosKeyboardDoneBar(),

                    // Clean Sticky Footer CTA
                    if (bottomInset == 0)
                      Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                      decoration: const BoxDecoration(
                        color: AppColors.monzoSurface,
                        border: Border(
                          top: BorderSide(color: AppColors.monzoBorder),
                        ),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: CopilotSoftButton(
                                  label: _isSubmitting
                                      ? 'MENYIAPKAN KASKU...'
                                      : 'MULAI GUNAKAN KASKU',
                                  icon: Icons.arrow_forward_rounded,
                                  isSolid: true,
                                  onTap: _isSubmitting ? null : _submit,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: 12,
                                    color: AppColors.monzoTextTertiary,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'Data tersimpan aman secara lokal di perangkatmu',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.monzoTextTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Crisp white mini version of KasKu 5B Royal Cobalt Ascend Bars logo
class _OnboardingBrandBarsPainter extends CustomPainter {
  const _OnboardingBrandBarsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final p1 = Paint()..color = Colors.white.withOpacity(0.55);
    final p2 = Paint()..color = Colors.white.withOpacity(0.80);
    final p3 = Paint()..color = Colors.white;

    final barW = w * 0.17;
    final radius = Radius.circular(barW * 0.5);
    final bottom = h * 0.76;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.20, h * 0.50, w * 0.20 + barW, bottom),
        radius,
      ),
      p1,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.42, h * 0.36, w * 0.42 + barW, bottom),
        radius,
      ),
      p2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.64, h * 0.22, w * 0.64 + barW, bottom),
        radius,
      ),
      p3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
