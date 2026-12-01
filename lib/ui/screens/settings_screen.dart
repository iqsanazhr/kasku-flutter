import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_config.dart';
import '../../data/preferences/ai_preferences.dart';
import '../../data/preferences/user_preferences.dart';
import '../../data/remote/ai_service.dart';
import '../../data/repository/kasku_repository.dart';
import '../../domain/models/transaction_models.dart';
import '../components/apple_components.dart';
import '../components/feature_tutorial_overlay.dart';
import '../components/top_notif.dart';
import '../components/wallet_manager_sheet.dart';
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
      setState(() => _availableModels = models);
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
    setState(() => _isTestingConnection = true);
    try {
      final msg = await aiService.testConnection(
        provider: aiPrefs.aiProvider,
        geminiApiKey: _geminiKeyController.text,
        geminiModel: _geminiModelController.text,
        lmStudioUrl: _lmUrlController.text,
        lmStudioModel: _lmModelController.text,
      );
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
    final userPrefs = context.watch<UserPreferences>();
    final aiPrefs = context.watch<AiPreferences>();
    final repo = context.watch<KasKuRepository>();
    final aiService = context.read<AiService>();
    context.watch<CurrencyConfig>();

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
            'Pilih mata uang utama (USD, EUR, SGD, JPY, GBP, IDR) dengan konversi dinamis otomatis ke seluruh tampilan aplikasi.',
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

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 14, 18, 10),
                child: Text(
                  'Pengaturan',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.monzoTextPrimary,
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 115),
                  children: [
                    // 1. PROFIL PENGGUNA
                    AppleCard(
                      key: _profileKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: const BoxDecoration(
                                  color: AppColors.monzoAvatarBg,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  userInitial,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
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
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15.5,
                                        color: AppColors.monzoTextPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Nama panggilan untuk sapaan personal',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.monzoTextSecondary,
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
                                  decoration: InputDecoration(
                                    labelText: 'Nama Panggilan',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              ElevatedButton(
                                onPressed: () async {
                                  await userPrefs.saveUserName(_nameController.text);
                                  TopNotif.showSuccess(
                                      'Profil Disimpan', 'Nama panggilan diperbarui.');
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.monzoTeal,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(78, 52),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text('Simpan'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. MATA UANG & KURS
                    AppleCard(
                      key: _currencyKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Mata Uang Utama',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15.5,
                              color: AppColors.monzoTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Konversi otomatis seluruh saldo & transaksi',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.monzoTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: CurrencyConfig.supportedCurrencies.map((c) {
                              final sel = userPrefs.selectedCurrency == c.code;
                              return ChoiceChip(
                                label: Text('${c.code} (${c.symbol})'),
                                selected: sel,
                                selectedColor: AppColors.monzoTealLight,
                                onSelected: (_) async {
                                  await userPrefs.saveSelectedCurrency(c.code);
                                  TopNotif.showInfo(
                                    'Mata Uang Diubah',
                                    'Tampilan sekarang menggunakan ${c.name} (${c.code}).',
                                  );
                                },
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // LIVE CURRENCY CARD
                    const CurrencyExchangeCard(),
                    const SizedBox(height: 16),

                    // 3. MANAJEMEN DOMPET
                    AppleCard(
                      key: _walletsKey,
                      onTap: () => showWalletManagerSheet(context),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.monzoCoralPillLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: AppColors.monzoCoral,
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
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: AppColors.monzoTextPrimary,
                                  ),
                                ),
                                Text(
                                  '${repo.accounts.length} dompet aktif terdaftar',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.monzoTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.monzoTextSecondary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 4. KONFIGURASI AI ENGINE
                    AppleCard(
                      key: _aiConfigKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.auto_awesome_rounded,
                                  color: AppColors.monzoTeal, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Mesin Kecerdasan Buatan (AI)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15.5,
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
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _geminiModelController,
                                    decoration: InputDecoration(
                                      labelText: 'Model Gemini',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: _isFetchingModels
                                      ? null
                                      : () => _fetchModels(aiService),
                                  tooltip: 'Ambil Daftar Model',
                                  icon: _isFetchingModels
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : const Icon(Icons.refresh_rounded,
                                          color: AppColors.monzoTeal),
                                ),
                              ],
                            ),
                            if (_availableModels.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 36,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _availableModels.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 6),
                                  itemBuilder: (_, idx) {
                                    final m = _availableModels[idx];
                                    return ActionChip(
                                      label: Text(m.id,
                                          style: const TextStyle(fontSize: 11)),
                                      onPressed: () => setState(
                                          () => _geminiModelController.text = m.id),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ] else ...[
                            TextField(
                              controller: _lmUrlController,
                              decoration: InputDecoration(
                                labelText: 'LM Studio Base URL',
                                hintText: 'http://10.0.2.2:1234/v1',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _lmModelController,
                              decoration: InputDecoration(
                                labelText: 'Model Identifier',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _isTestingConnection
                                      ? null
                                      : () => _testConnection(aiService, aiPrefs),
                                  icon: _isTestingConnection
                                      ? const SizedBox(
                                          width: 15,
                                          height: 15,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : const Icon(Icons.network_check_rounded,
                                          size: 18),
                                  label: const Text('Tes Koneksi'),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(44),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () async {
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
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.monzoTeal,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(44),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Text('Simpan AI',
                                      style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 5. PUTAR ULANG TUTORIAL
                    AppleCard(
                      onTap: () async {
                        await userPrefs.resetTutorial();
                        TopNotif.showInfo(
                          'Tutorial Direset',
                          'Panduan interaktif akan muncul kembali di tiap halaman.',
                        );
                        widget.onNavigateToDashboard();
                      },
                      child: const Row(
                        children: [
                          Icon(Icons.help_outline_rounded, color: AppColors.monzoTeal),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Putar Ulang Panduan Interaktif',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: AppColors.monzoTextPrimary,
                              ),
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: AppColors.monzoTextSecondary),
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
    );
  }
}
