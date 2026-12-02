import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/currency_config.dart';
import 'data/local/kasku_database.dart';
import 'data/preferences/ai_preferences.dart';
import 'data/preferences/user_preferences.dart';
import 'data/remote/ai_service.dart';
import 'data/repository/kasku_repository.dart';
import 'providers/ai_insights_provider.dart';
import 'providers/currency_provider.dart';
import 'ui/components/add_transaction_sheet.dart';
import 'ui/components/copilot_split_nav_bar.dart';
import 'ui/components/top_notif.dart';
import 'ui/screens/ai_chat_screen.dart';
import 'ui/screens/ai_insights_screen.dart';
import 'ui/screens/dashboard_screen.dart';
import 'ui/screens/onboarding_dialog.dart';
import 'ui/screens/receipt_scanner_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/splash_screen.dart';
import 'ui/screens/transaction_detail_screen.dart';
import 'ui/screens/transactions_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  final repository = KasKuRepository(KasKuDatabase.instance);
  final userPreferences = UserPreferences();
  final aiPreferences = AiPreferences();
  final aiService = AiService();

  await Future.wait([
    repository.init(),
    userPreferences.load(),
    aiPreferences.load(),
  ]);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: repository),
        ChangeNotifierProvider.value(value: userPreferences),
        ChangeNotifierProvider.value(value: aiPreferences),
        ChangeNotifierProvider.value(value: CurrencyConfig.instance),
        Provider.value(value: aiService),
        ChangeNotifierProvider(create: (_) => CurrencyProvider()),
        ChangeNotifierProvider(
          create: (_) => AiInsightsProvider(
            repository: repository,
            aiService: aiService,
            aiPreferences: aiPreferences,
          ),
        ),
      ],
      child: const KasKuApp(),
    ),
  );
}

class KasKuApp extends StatefulWidget {
  const KasKuApp({super.key});

  @override
  State<KasKuApp> createState() => _KasKuAppState();
}

class _KasKuAppState extends State<KasKuApp> {
  bool _isSplashShowing = true;

  @override
  Widget build(BuildContext context) {
    final userPrefs = context.watch<UserPreferences>();

    return MaterialApp(
      title: 'KasKu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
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
            : Stack(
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
