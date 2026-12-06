import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/currency_config.dart';
import '../data/preferences/ai_preferences.dart';
import '../data/preferences/user_preferences.dart';
import '../data/remote/ai_service.dart';
import '../controllers/kasku_controller.dart';
import '../models/transaction_models.dart';
import '../widgets/apple_components.dart';
import '../widgets/feature_tutorial_overlay.dart';
import '../widgets/top_notif.dart';
import '../widgets/wallet_manager_sheet.dart';
import 'currency_card.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback onNavigateToDashboard;

  const SettingsScreen({
    super.key,
    required this.onNavigateToDashboard,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameController = TextEditingController();
  final _geminiKeyController = TextEditingController();
  final _geminiModelController = TextEditingController();
  final _lmUrlController = TextEditingController();
  final _lmModelController = TextEditingController();

  bool _isApiKeyVisible = false;
  bool _isTestingConnection = false;
  bool _isFetchingModels = false;
  List<GeminiModelInfo> _availableModels = [];
  bool _initializedControllers = false;

  int _tutorialStepIndex = 0;
  final _profileKey = GlobalKey();
  final _currencyKey = GlobalKey();
  final _walletsKey = GlobalKey();
  final _aiConfigKey = GlobalKey();

  @override
  void dispose() {
    _nameController.dispose();
    _geminiKeyController.dispose();
    _geminiModelController.dispose();
    _lmUrlController.dispose();
    _lmModelController.dispose();
    super.dispose();
  }

  void _syncControllers(UserPreferences userPrefs, AiPreferences aiPrefs) {
    if (_initializedControllers) return;
    _nameController.text = userPrefs.userName;
    _geminiKeyController.text = aiPrefs.geminiApiKey;
    _geminiModelController.text = aiPrefs.geminiModel;
    _lmUrlController.text = aiPrefs.lmStudioUrl;
    _lmModelController.text = aiPrefs.lmStudioModel;
    _initializedControllers = true;
  }

  Future<void> _fetchModels(AiService aiService) async {
    setState(() => _isFetchingModels = true);
    try {
      final models =
          await aiService.fetchAvailableGeminiModels(_geminiKeyController.text);
      setState(() {
        _availableModels = models;
        if (models.isNotEmpty &&
            !models.any((m) => m.id == _geminiModelController.text.trim())) {
          _geminiModelController.text = models.first.id;
        }
      });
      TopNotif.showSuccess(
        'Model Ditemukan',
        '${models.length} model Gemini tersedia untuk API Key ini.',
      );
    } catch (e) {
      TopNotif.showError(
        'Gagal Memuat Model',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _isFetchingModels = false);
    }
  }

  Future<void> _testConnection(AiService aiService, AiPreferences aiPrefs) async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isTestingConnection = true);
    try {
      final msg = await aiService.testConnection(
        provider: aiPrefs.aiProvider,
        geminiApiKey: _geminiKeyController.text,
        geminiModel: _geminiModelController.text,
        lmStudioUrl: _lmUrlController.text,
        lmStudioModel: _lmModelController.text,
      );
      if (aiPrefs.aiProvider == AiProvider.gemini) {
        final workingModel =
            aiService.lastWorkingGeminiModel ?? _geminiModelController.text.trim();
        if (workingModel.isNotEmpty) {
          _geminiModelController.text = workingModel;
        }
        await aiPrefs.saveGeminiConfig(
          _geminiKeyController.text,
          _geminiModelController.text,
        );
      } else {
        await aiPrefs.saveLmStudioConfig(
          _lmUrlController.text,
          _lmModelController.text,
        );
      }
      TopNotif.showSuccess('Tes Koneksi Berhasil', msg);
    } catch (e) {
      TopNotif.showError(
        'Koneksi Gagal',
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _isTestingConnection = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userPrefs = Get.find<UserPreferences>();
    final aiPrefs = Get.find<AiPreferences>();
    final repo = Get.find<KasKuController>();
    final aiService = Get.find<AiService>();
    final auth = Get.find<AuthController>();

    return Obx(() {
      CurrencyConfig.instance.currentCurrency;
      _syncControllers(userPrefs, aiPrefs);

      final userInitial = userPrefs.userName.trim().isNotEmpty
          ? userPrefs.userName.trim()[0].toUpperCase()
          : 'K';

    final tutorialSteps = [
      TutorialStep(
        id: 'settings_profile',
        title: 'Profil Pengguna',
        description:
            'Ubah nama panggilan Anda agar KasKu AI dan salam beranda menyapa Anda secara personal.',
        category: 'Profil',
        icon: Icons.person_rounded,
        targetKey: _profileKey,
      ),
      TutorialStep(
        id: 'settings_currency',
        title: 'Mata Uang & Kurs Global',
        description:
            'Pilih mata uang utama dengan konversi dinamis otomatis ke seluruh tampilan aplikasi.',
        category: 'Mata Uang',
        icon: Icons.currency_exchange_rounded,
        targetKey: _currencyKey,
      ),
      TutorialStep(
        id: 'settings_wallets',
        title: 'Manajemen Dompet',
        description:
            'Tambah, ubah, atau hapus rekening bank, e-wallet, dan dompet tunai Anda.',
        category: 'Dompet',
        icon: Icons.account_balance_wallet_rounded,
        targetKey: _walletsKey,
      ),
      TutorialStep(
        id: 'settings_ai',
        title: 'Konfigurasi Mesin AI',
        description:
            'Atur API Key Google Gemini atau endpoint lokal LM Studio untuk mengaktifkan AI Vision OCR dan asisten chat.',
        category: 'AI Engine',
        icon: Icons.auto_awesome_rounded,
        targetKey: _aiConfigKey,
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          const CopilotAtmosphericBackdrop(height: 220),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 12, 18, 12),
                  child: Text(
                    'Pengaturan',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 118),
                    children: [
                      // 1. PROFIL PENGGUNA
                      AppleCard(
                        key: _profileKey,
                        cornerRadius: 24,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(
                                    color: AppColors.monzoAvatarBg,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    userInitial,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 17,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Profil Pengguna',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                          color: AppColors.monzoTextPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Nama panggilan untuk sapaan personal',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.monzoTextTertiary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _nameController,
                                    decoration: const InputDecoration(
                                      labelText: 'Nama Panggilan',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                CopilotSoftButton(
                                  label: 'SIMPAN',
                                  onTap: () async {
                                    await userPrefs.saveUserName(_nameController.text);
                                    TopNotif.showSuccess(
                                      'Profil Disimpan',
                                      'Nama panggilan diperbarui.',
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 2. MATA UANG & KURS
                      const CopilotSectionHeader(title: 'Mata Uang & Valas'),
                      const SizedBox(height: 10),
                      AppleCard(
                        key: _currencyKey,
                        cornerRadius: 24,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Mata Uang Utama',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: AppColors.monzoTextPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Konversi otomatis seluruh saldo & transaksi',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.monzoTextTertiary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: CurrencyConfig.supportedCurrencies.map((c) {
                                final sel = userPrefs.selectedCurrency == c.code;
                                return PressableScale(
                                  onTap: () async {
                                    await userPrefs.saveSelectedCurrency(c.code);
                                    TopNotif.showInfo(
                                      'Mata Uang Diubah',
                                      'Tampilan sekarang menggunakan ${c.name} (${c.code}).',
                                    );
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    curve: EmilCurves.easeOut,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: sel
                                          ? AppColors.copilotBlueSoft
                                          : AppColors.monzoElevated,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: sel
                                            ? AppColors.copilotBlueBorder
                                            : Colors.transparent,
                                      ),
                                    ),
                                    child: Text(
                                      '${c.code} (${c.symbol})',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight:
                                            sel ? FontWeight.w600 : FontWeight.w500,
                                        color: sel
                                            ? AppColors.copilotBlue
                                            : AppColors.monzoTextSecondary,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const CurrencyExchangeCard(),
                      const SizedBox(height: 18),

                      // 3. MANAJEMEN DOMPET
                      const CopilotSectionHeader(title: 'Rekening & Dompet'),
                      const SizedBox(height: 10),
                      AppleCard(
                        key: _walletsKey,
                        cornerRadius: 24,
                        onTap: () => showWalletManagerSheet(context),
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
                                Icons.account_balance_wallet_rounded,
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
                                    'Kelola Dompet & Rekening',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14.5,
                                      color: AppColors.monzoTextPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${repo.accounts.length} dompet aktif terdaftar',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.monzoTextTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.monzoTextTertiary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 4. KONFIGURASI AI ENGINE
                      const CopilotSectionHeader(title: 'Kecerdasan Buatan (AI)'),
                      const SizedBox(height: 10),
                      AppleCard(
                        key: _aiConfigKey,
                        cornerRadius: 24,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.auto_awesome_rounded,
                                    color: AppColors.copilotBlue, size: 19),
                                SizedBox(width: 8),
                                Text(
                                  'Provider AI Aktif',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: AppColors.monzoTextPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            AppleSegmentedControl<AiProvider>(
                              items: AiProvider.values,
                              selectedItem: aiPrefs.aiProvider,
                              onItemSelected: (p) => aiPrefs.saveAiProvider(p),
                              labelProvider: (p) =>
                                  p == AiProvider.gemini ? 'Google Gemini' : 'LM Studio',
                            ),
                            const SizedBox(height: 14),
                            if (aiPrefs.aiProvider == AiProvider.gemini) ...[
                              TextField(
                                controller: _geminiKeyController,
                                obscureText: !_isApiKeyVisible,
                                decoration: InputDecoration(
                                  labelText: 'Gemini API Key',
                                  suffixIcon: IconButton(
                                    icon: Icon(_isApiKeyVisible
                                        ? Icons.visibility_off_rounded
                                        : Icons.visibility_rounded),
                                    onPressed: () => setState(
                                        () => _isApiKeyVisible = !_isApiKeyVisible),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _geminiModelController,
                                      decoration: const InputDecoration(
                                        labelText: 'Model Gemini',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  PressableScale(
                                    onTap: _isFetchingModels
                                        ? null
                                        : () => _fetchModels(aiService),
                                    child: Container(
                                      width: 46,
                                      height: 46,
                                      decoration: const BoxDecoration(
                                        color: AppColors.monzoElevated,
                                        shape: BoxShape.circle,
                                      ),
                                      child: _isFetchingModels
                                          ? const Padding(
                                              padding: EdgeInsets.all(13),
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppColors.copilotBlue,
                                              ),
                                            )
                                          : const Icon(Icons.refresh_rounded,
                                              color: AppColors.copilotBlue, size: 20),
                                    ),
                                  ),
                                ],
                              ),
                              if (_availableModels.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 36,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: _availableModels.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 6),
                                    itemBuilder: (_, idx) {
                                      final m = _availableModels[idx];
                                      return PressableScale(
                                        onTap: () => setState(
                                            () => _geminiModelController.text = m.id),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: AppColors.copilotBlueSoft,
                                            borderRadius: BorderRadius.circular(100),
                                          ),
                                          child: Text(
                                            m.id,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.copilotBlue,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ] else ...[
                              TextField(
                                controller: _lmUrlController,
                                decoration: const InputDecoration(
                                  labelText: 'LM Studio Base URL',
                                  hintText: 'http://10.0.2.2:1234/v1',
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _lmModelController,
                                decoration: const InputDecoration(
                                  labelText: 'Model Identifier',
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: CopilotSoftButton(
                                    label: _isTestingConnection ? 'MENGUJI...' : 'TES KONEKSI',
                                    icon: Icons.network_check_rounded,
                                    isPrimary: false,
                                    onTap: _isTestingConnection
                                        ? null
                                        : () => _testConnection(aiService, aiPrefs),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: CopilotSoftButton(
                                    label: 'SIMPAN AI',
                                    icon: Icons.check_rounded,
                                    onTap: () async {
                                      if (aiPrefs.aiProvider == AiProvider.gemini) {
                                        await aiPrefs.saveGeminiConfig(
                                          _geminiKeyController.text,
                                          _geminiModelController.text,
                                        );
                                      } else {
                                        await aiPrefs.saveLmStudioConfig(
                                          _lmUrlController.text,
                                          _lmModelController.text,
                                        );
                                      }
                                      TopNotif.showSuccess(
                                        'Konfigurasi AI Disimpan',
                                        'Pengaturan AI telah diperbarui.',
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 5. PUTAR ULANG TUTORIAL
                      const CopilotSectionHeader(title: 'Bantuan'),
                      const SizedBox(height: 10),
                      AppleCard(
                        cornerRadius: 24,
                        onTap: () async {
                          await userPrefs.resetTutorial();
                          TopNotif.showInfo(
                            'Tutorial Direset',
                            'Panduan interaktif akan muncul kembali di tiap halaman.',
                          );
                          widget.onNavigateToDashboard();
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: ShapeDecoration(
                                color: AppColors.monzoElevated,
                                shape: AppColors.squircle(12),
                              ),
                              child: const Icon(Icons.help_outline_rounded,
                                  color: AppColors.copilotBlue, size: 19),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Putar Ulang Panduan Interaktif',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: AppColors.monzoTextPrimary,
                                ),
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                color: AppColors.monzoTextTertiary),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 6. AKUN & SINKRONISASI CLOUD (MODUL 13-14)
                      const CopilotSectionHeader(title: 'Akun & Sinkronisasi'),
                      const SizedBox(height: 10),
                      AppleCard(
                        cornerRadius: 24,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: ShapeDecoration(
                                    color: repo.isOfflineMode
                                        ? AppColors.monzoElevated
                                        : AppColors.copilotBlueSoft,
                                    shape: AppColors.squircle(12),
                                  ),
                                  child: Icon(
                                    repo.isOfflineMode
                                        ? Icons.cloud_off_rounded
                                        : Icons.cloud_done_rounded,
                                    color: repo.isOfflineMode
                                        ? AppColors.monzoTextSecondary
                                        : AppColors.copilotBlue,
                                    size: 19,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        auth.user?.email ?? 'offline@kasku.local',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5,
                                          color: AppColors.monzoTextPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        repo.isOfflineMode
                                            ? 'Mode Offline (Cache SQLite Lokal)'
                                            : 'Tersinkron dengan Supabase RLS',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.monzoTextTertiary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Sinkronkan Data',
                                  onPressed: () async {
                                    await repo.refreshAll(syncRemote: true);
                                    TopNotif.showInfo(
                                      'Sinkronisasi Selesai',
                                      repo.isOfflineMode
                                          ? 'Data dimuat dari cache SQLite lokal.'
                                          : 'Data berhasil disinkronkan dengan Supabase.',
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.sync_rounded,
                                    color: AppColors.copilotBlue,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 22, color: AppColors.monzoBorder),
                            SizedBox(
                              width: double.infinity,
                              child: CopilotSoftButton(
                                label: 'KELUAR AKUN (LOGOUT)',
                                icon: Icons.logout_rounded,
                                isPrimary: false,
                                customColor: AppColors.monzoExpenseRed,
                                onTap: () async {
                                  await auth.logout();
                                },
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
          if (!userPrefs.isTutorialSettingsCompleted)
            FeatureTutorialOverlay(
              steps: tutorialSteps,
              currentStepIndex: _tutorialStepIndex,
              onNext: () => setState(() => _tutorialStepIndex++),
              onBack: () => setState(() => _tutorialStepIndex--),
              onSkip: () => userPrefs.setTutorialSettingsCompleted(true),
              onFinish: () => userPrefs.setTutorialSettingsCompleted(true),
            ),
        ],
      ),
    );
    });
  }
}
