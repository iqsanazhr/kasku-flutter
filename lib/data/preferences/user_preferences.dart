import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/utils/currency_config.dart';

class UserPreferences extends ChangeNotifier {
  static const _keyUserName = 'user_name';
  static const _keyOnboardingCompleted = 'onboarding_completed';
  static const _keyTutorialCompleted = 'tutorial_completed';
  static const _keyTutorialTransactions = 'tutorial_transactions_completed';
  static const _keyTutorialInsights = 'tutorial_insights_completed';
  static const _keyTutorialSettings = 'tutorial_settings_completed';
  static const _keyTutorialAiChat = 'tutorial_ai_chat_completed';
  static const _keySelectedCurrency = 'selected_currency';

  bool _loaded = false;
  bool get isLoaded => _loaded;

  String _userName = '';
  String get userName => _userName;

  bool _isOnboardingCompleted = false;
  bool get isOnboardingCompleted => _isOnboardingCompleted;

  bool _isTutorialCompleted = false;
  bool get isTutorialCompleted => _isTutorialCompleted;

  bool _isTutorialTransactionsCompleted = false;
  bool get isTutorialTransactionsCompleted => _isTutorialTransactionsCompleted;

  bool _isTutorialInsightsCompleted = false;
  bool get isTutorialInsightsCompleted => _isTutorialInsightsCompleted;

  bool _isTutorialSettingsCompleted = false;
  bool get isTutorialSettingsCompleted => _isTutorialSettingsCompleted;

  bool _isTutorialAiChatCompleted = false;
  bool get isTutorialAiChatCompleted => _isTutorialAiChatCompleted;

  String _selectedCurrency = 'IDR';
  String get selectedCurrency => _selectedCurrency;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _userName = prefs.getString(_keyUserName) ?? '';
    _isOnboardingCompleted = prefs.getBool(_keyOnboardingCompleted) ?? false;
    _isTutorialCompleted = prefs.getBool(_keyTutorialCompleted) ?? false;
    _isTutorialTransactionsCompleted = prefs.getBool(_keyTutorialTransactions) ?? false;
    _isTutorialInsightsCompleted = prefs.getBool(_keyTutorialInsights) ?? false;
    _isTutorialSettingsCompleted = prefs.getBool(_keyTutorialSettings) ?? false;
    _isTutorialAiChatCompleted = prefs.getBool(_keyTutorialAiChat) ?? false;
    _selectedCurrency = prefs.getString(_keySelectedCurrency) ?? 'IDR';
    CurrencyConfig.instance.setCurrentCurrency(_selectedCurrency);
    _loaded = true;
    notifyListeners();
  }

  Future<void> saveSelectedCurrency(String code) async {
    final normalized = code.trim().toUpperCase();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySelectedCurrency, normalized);
    _selectedCurrency = normalized;
    CurrencyConfig.instance.setCurrentCurrency(normalized);
    notifyListeners();
  }

  Future<void> saveUserName(String name) async {
    final trimmed = name.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserName, trimmed);
    _userName = trimmed;
    notifyListeners();
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingCompleted, completed);
    _isOnboardingCompleted = completed;
    notifyListeners();
  }

  Future<void> setTutorialCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialCompleted, completed);
    _isTutorialCompleted = completed;
    notifyListeners();
  }

  Future<void> setTutorialTransactionsCompleted([bool completed = true]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialTransactions, completed);
    _isTutorialTransactionsCompleted = completed;
    notifyListeners();
  }

  Future<void> setTutorialInsightsCompleted([bool completed = true]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialInsights, completed);
    _isTutorialInsightsCompleted = completed;
    notifyListeners();
  }

  Future<void> setTutorialSettingsCompleted([bool completed = true]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialSettings, completed);
    _isTutorialSettingsCompleted = completed;
    notifyListeners();
  }

  Future<void> setTutorialAiChatCompleted([bool completed = true]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialAiChat, completed);
    _isTutorialAiChatCompleted = completed;
    notifyListeners();
  }

  Future<void> resetTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialCompleted, false);
    await prefs.setBool(_keyTutorialTransactions, false);
    await prefs.setBool(_keyTutorialInsights, false);
    await prefs.setBool(_keyTutorialSettings, false);
    await prefs.setBool(_keyTutorialAiChat, false);
    _isTutorialCompleted = false;
    _isTutorialTransactionsCompleted = false;
    _isTutorialInsightsCompleted = false;
    _isTutorialSettingsCompleted = false;
    _isTutorialAiChatCompleted = false;
    notifyListeners();
  }
}
