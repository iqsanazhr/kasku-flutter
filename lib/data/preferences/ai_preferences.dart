import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/transaction_models.dart';

class AiPreferences extends ChangeNotifier {
  static const _keyAiProvider = 'ai_provider';
  static const _keyGeminiApiKey = 'gemini_api_key';
  static const _keyGeminiModel = 'gemini_model';
  static const _keyLmStudioUrl = 'lm_studio_url';
  static const _keyLmStudioModel = 'lm_studio_model';

  AiProvider _aiProvider = AiProvider.gemini;
  AiProvider get aiProvider => _aiProvider;

  String _geminiApiKey = '';
  String get geminiApiKey => _geminiApiKey;

  String _geminiModel = 'gemini-flash-latest';
  String get geminiModel => _geminiModel;

  String _lmStudioUrl = 'http://10.0.2.2:1234/v1';
  String get lmStudioUrl => _lmStudioUrl;

  String _lmStudioModel = 'gemma-3-4b-it';
  String get lmStudioModel => _lmStudioModel;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _aiProvider = AiProvider.fromString(prefs.getString(_keyAiProvider) ?? 'GEMINI');
    _geminiApiKey = prefs.getString(_keyGeminiApiKey) ?? '';
    _geminiModel = prefs.getString(_keyGeminiModel) ?? 'gemini-flash-latest';
    _lmStudioUrl = prefs.getString(_keyLmStudioUrl) ?? 'http://10.0.2.2:1234/v1';
    _lmStudioModel = prefs.getString(_keyLmStudioModel) ?? 'gemma-3-4b-it';
    notifyListeners();
  }

  Future<void> saveAiProvider(AiProvider provider) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAiProvider, provider.toPrefString());
    _aiProvider = provider;
    notifyListeners();
  }

  Future<void> saveGeminiConfig(String apiKey, String model) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyGeminiApiKey, apiKey.trim());
    await prefs.setString(_keyGeminiModel, model.trim());
    _geminiApiKey = apiKey.trim();
    _geminiModel = model.trim();
    notifyListeners();
  }

  Future<void> saveLmStudioConfig(String url, String model) async {
    final cleanedUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLmStudioUrl, cleanedUrl);
    await prefs.setString(_keyLmStudioModel, model.trim());
    _lmStudioUrl = cleanedUrl;
    _lmStudioModel = model.trim();
    notifyListeners();
  }
}
