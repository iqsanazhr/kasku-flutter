import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/utils/currency_config.dart';

/// Pengelolaan preferensi pengguna berbasis SharedPreferences + GetX reactive (Modul 10 & 08).
class UserPreferences extends GetxController {
  static const _keyUserName = 'user_name';
  static const _keyOnboardingCompleted = 'onboarding_completed';
  static const _keyTutorialCompleted = 'tutorial_completed';
  static const _keyTutorialTransactions = 'tutorial_transactions_completed';
  static const _keyTutorialInsights = 'tutorial_insights_completed';
  static const _keyTutorialSettings = 'tutorial_settings_completed';
  static const _keyTutorialAiChat = 'tutorial_ai_chat_completed';
  static const _keySelectedCurrency = 'selected_currency';

  final RxBool _loaded = false.obs;
  bool get isLoaded => _loaded.value;

  final RxString _userName = ''.obs;
  String get userName => _userName.value;

  final RxBool _isOnboardingCompleted = false.obs;
  bool get isOnboardingCompleted => _isOnboardingCompleted.value;

  final RxBool _isTutorialCompleted = false.obs;
  bool get isTutorialCompleted => _isTutorialCompleted.value;

  final RxBool _isTutorialTransactionsCompleted = false.obs;
  bool get isTutorialTransactionsCompleted =>
      _isTutorialTransactionsCompleted.value;

  final RxBool _isTutorialInsightsCompleted = false.obs;
  bool get isTutorialInsightsCompleted => _isTutorialInsightsCompleted.value;

  final RxBool _isTutorialSettingsCompleted = false.obs;
  bool get isTutorialSettingsCompleted => _isTutorialSettingsCompleted.value;

  final RxBool _isTutorialAiChatCompleted = false.obs;
  bool get isTutorialAiChatCompleted => _isTutorialAiChatCompleted.value;

  final RxString _selectedCurrency = 'IDR'.obs;
  String get selectedCurrency => _selectedCurrency.value;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _userName.value = prefs.getString(_keyUserName) ?? '';
    _isOnboardingCompleted.value =
        prefs.getBool(_keyOnboardingCompleted) ?? false;
    _isTutorialCompleted.value = prefs.getBool(_keyTutorialCompleted) ?? false;
    _isTutorialTransactionsCompleted.value =
        prefs.getBool(_keyTutorialTransactions) ?? false;
    _isTutorialInsightsCompleted.value =
        prefs.getBool(_keyTutorialInsights) ?? false;
    _isTutorialSettingsCompleted.value =
        prefs.getBool(_keyTutorialSettings) ?? false;
    _isTutorialAiChatCompleted.value =
        prefs.getBool(_keyTutorialAiChat) ?? false;
    _selectedCurrency.value = prefs.getString(_keySelectedCurrency) ?? 'IDR';
    CurrencyConfig.instance.setCurrentCurrency(_selectedCurrency.value);
    _loaded.value = true;
  }

  Future<void> saveSelectedCurrency(String code) async {
    final normalized = code.trim().toUpperCase();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySelectedCurrency, normalized);
    _selectedCurrency.value = normalized;
    CurrencyConfig.instance.setCurrentCurrency(normalized);
  }

  Future<void> saveUserName(String name) async {
    final trimmed = name.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserName, trimmed);
    _userName.value = trimmed;
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingCompleted, completed);
    _isOnboardingCompleted.value = completed;
  }

  Future<void> setTutorialCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialCompleted, completed);
    _isTutorialCompleted.value = completed;
  }

  Future<void> setTutorialTransactionsCompleted([bool completed = true]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialTransactions, completed);
    _isTutorialTransactionsCompleted.value = completed;
  }

  Future<void> setTutorialInsightsCompleted([bool completed = true]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialInsights, completed);
    _isTutorialInsightsCompleted.value = completed;
  }

  Future<void> setTutorialSettingsCompleted([bool completed = true]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialSettings, completed);
    _isTutorialSettingsCompleted.value = completed;
  }

  Future<void> setTutorialAiChatCompleted([bool completed = true]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialAiChat, completed);
    _isTutorialAiChatCompleted.value = completed;
  }

  Future<void> resetTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialCompleted, false);
    await prefs.setBool(_keyTutorialTransactions, false);
    await prefs.setBool(_keyTutorialInsights, false);
    await prefs.setBool(_keyTutorialSettings, false);
    await prefs.setBool(_keyTutorialAiChat, false);
    _isTutorialCompleted.value = false;
    _isTutorialTransactionsCompleted.value = false;
    _isTutorialInsightsCompleted.value = false;
    _isTutorialSettingsCompleted.value = false;
    _isTutorialAiChatCompleted.value = false;
  }
}
