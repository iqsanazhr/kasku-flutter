import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'bindings/app_binding.dart';
import 'config/env.dart';
import 'controllers/ai_insights_controller.dart';
import 'controllers/kasku_controller.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'data/preferences/ai_preferences.dart';
import 'data/preferences/user_preferences.dart';
import 'views/ai_chat_screen.dart';
import 'views/ai_insights_screen.dart';
import 'views/auth_gate.dart';
import 'views/dashboard_screen.dart';
import 'views/onboarding_dialog.dart';
import 'views/receipt_scanner_screen.dart';
import 'views/settings_screen.dart';
import 'views/splash_screen.dart';
import 'views/transaction_detail_screen.dart';
import 'views/transactions_screen.dart';
import 'widgets/add_transaction_sheet.dart';
import 'widgets/copilot_split_nav_bar.dart';
import 'widgets/top_notif.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  if (Env.isSupabaseConfigured) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      anonKey: Env.supabaseAnonKey,
    );
  }

  final userPreferences = UserPreferences();
  final aiPreferences = AiPreferences();

  await Future.wait([
    userPreferences.load(),
    aiPreferences.load(),
  ]);

  final binding = AppBinding.createDefault(
    userPreferences: userPreferences,
    aiPreferences: aiPreferences,
  );
  binding.dependencies();

  await Get.find<KasKuController>().init(syncRemote: false);

  runApp(KasKuApp(initialBinding: binding));
}

class KasKuApp extends StatefulWidget {
  final Bindings? initialBinding;

  const KasKuApp({super.key, this.initialBinding});

  @override
  State<KasKuApp> createState() => _KasKuAppState();
}

class _KasKuAppState extends State<KasKuApp> {
  bool _isSplashShowing = true;
  Worker? _aiNoticeWorker;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<AiInsightsController>()) {
      final aiCtrl = Get.find<AiInsightsController>();
      _aiNoticeWorker = ever<AiActionNotice?>(aiCtrl.lastActionNotice, (notice) {
        if (notice == null) return;
        switch (notice.level) {
          case AiNoticeLevel.success:
            TopNotif.showSuccess(notice.title, notice.message);
            break;
          case AiNoticeLevel.warning:
            TopNotif.showWarning(notice.title, notice.message);
            break;
          case AiNoticeLevel.error:
            TopNotif.showError(notice.title, notice.message);
            break;
        }
      });
    }
  }

  @override
  void dispose() {
    _aiNoticeWorker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userPrefs = Get.find<UserPreferences>();

    return GetMaterialApp(
      title: 'KasKu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialBinding: widget.initialBinding,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 360),
        switchInCurve: EmilCurves.easeOut,
        switchOutCurve: EmilCurves.easeOut,
        child: _isSplashShowing
            ? KasKuSplashScreen(
                key: const ValueKey('splash'),
                onSplashFinished: () {
                  if (mounted) setState(() => _isSplashShowing = false);
                },
              )
            : AuthGate(
                key: const ValueKey('auth_gate'),
                authenticatedBuilder: (_) => Obx(
                  () => Stack(
                    key: const ValueKey('main_root'),
                    children: [
                      ImageFiltered(
                        imageFilter: !userPrefs.isOnboardingCompleted
                            ? ImageFilter.blur(sigmaX: 16, sigmaY: 16)
                            : ImageFilter.blur(sigmaX: 0, sigmaY: 0),
                        child: const MainAppContainer(),
                      ),
                      if (!userPrefs.isOnboardingCompleted)
                        OnboardingDialog(
                          onCompleted: () {},
                        ),
                      const TopNotifHost(),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class MainAppContainer extends StatefulWidget {
  const MainAppContainer({super.key});

  @override
  State<MainAppContainer> createState() => _MainAppContainerState();
}

class _MainAppContainerState extends State<MainAppContainer> {
  // 0: Home, 1: Riwayat, 2: Tren, 3: Setelan
  int _currentTabIndex = 0;

  void _openTransactionDetail(int transactionId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TransactionDetailScreen(transactionId: transactionId),
      ),
    );
  }

  void _openScanner() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReceiptScannerScreen(
          onNavigateBack: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  void _openAiChat() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiChatScreen(
          onNavigateBack: () => Navigator.of(context).pop(),
          onNavigateToSettings: () {
            Navigator.of(context).pop();
            setState(() => _currentTabIndex = 3);
          },
        ),
      ),
    );
  }

  void _openQuickAdd() {
    showAddTransactionSheet(
      context,
      onOpenScanner: _openScanner,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    Widget currentScreen;
    switch (_currentTabIndex) {
      case 0:
        currentScreen = DashboardScreen(
          onNavigateToTransactions: () => setState(() => _currentTabIndex = 1),
          onNavigateToScanner: _openScanner,
          onNavigateToInsights: () => setState(() => _currentTabIndex = 2),
          onNavigateToSettings: () => setState(() => _currentTabIndex = 3),
          onNavigateToAiChat: _openAiChat,
          onTransactionClick: _openTransactionDetail,
        );
        break;
      case 1:
        currentScreen = TransactionsScreen(
          onTransactionClick: _openTransactionDetail,
          onNavigateToScanner: _openScanner,
        );
        break;
      case 2:
        currentScreen = AiInsightsScreen(
          onNavigateToAiChat: _openAiChat,
        );
        break;
      case 3:
        currentScreen = SettingsScreen(
          onNavigateToDashboard: () => setState(() => _currentTabIndex = 0),
        );
        break;
      default:
        currentScreen = DashboardScreen(
          onNavigateToTransactions: () => setState(() => _currentTabIndex = 1),
          onNavigateToScanner: _openScanner,
          onNavigateToInsights: () => setState(() => _currentTabIndex = 2),
          onNavigateToSettings: () => setState(() => _currentTabIndex = 3),
          onNavigateToAiChat: _openAiChat,
          onTransactionClick: _openTransactionDetail,
        );
    }

    return Scaffold(
      backgroundColor: AppColors.ceramicBackground,
      body: Stack(
        children: [
          Positioned.fill(child: currentScreen),
          if (!isKeyboardOpen)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: CopilotSplitNavBar(
                currentIndex: _currentTabIndex,
                onTabSelected: (idx) => setState(() => _currentTabIndex = idx),
                onPrimaryActionTap: _openQuickAdd,
                onScanActionTap: _openScanner,
              ),
            ),
        ],
      ),
    );
  }
}
