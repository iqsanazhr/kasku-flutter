import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/transaction_models.dart';

/// Preferensi konfigurasi mesin AI (Gemini / LM Studio) berbasis GetX reactive.
class AiPreferences extends GetxController {
  static const _keyAiProvider = 'ai_provider';
  static const _keyGeminiApiKey = 'gemini_api_key';
  static const _keyGeminiModel = 'gemini_model';
  static const _keyLmStudioUrl = 'lm_studio_url';
  static const _keyLmStudioModel = 'lm_studio_model';

  final Rx<AiProvider> _aiProvider = AiProvider.gemini.obs;
  AiProvider get aiProvider => _aiProvider.value;

  final RxString _geminiApiKey = ''.obs;
  String get geminiApiKey => _geminiApiKey.value;

  final RxString _geminiModel = 'gemini-flash-latest'.obs;
  String get geminiModel => _geminiModel.value;

  final RxString _lmStudioUrl = 'http://10.0.2.2:1234/v1'.obs;
  String get lmStudioUrl => _lmStudioUrl.value;

  final RxString _lmStudioModel = 'gemma-3-4b-it'.obs;
  String get lmStudioModel => _lmStudioModel.value;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _aiProvider.value =
        AiProvider.fromString(prefs.getString(_keyAiProvider) ?? 'GEMINI');
    _geminiApiKey.value = prefs.getString(_keyGeminiApiKey) ?? '';
    _geminiModel.value =
        prefs.getString(_keyGeminiModel) ?? 'gemini-flash-latest';
    _lmStudioUrl.value =
        prefs.getString(_keyLmStudioUrl) ?? 'http://10.0.2.2:1234/v1';
    _lmStudioModel.value =
        prefs.getString(_keyLmStudioModel) ?? 'gemma-3-4b-it';
  }

  Future<void> saveAiProvider(AiProvider provider) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAiProvider, provider.toPrefString());
    _aiProvider.value = provider;
  }

  Future<void> saveGeminiConfig(String apiKey, String model) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyGeminiApiKey, apiKey.trim());
    await prefs.setString(_keyGeminiModel, model.trim());
    _geminiApiKey.value = apiKey.trim();
    _geminiModel.value = model.trim();
  }

  Future<void> saveLmStudioConfig(String url, String model) async {
    final cleanedUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLmStudioUrl, cleanedUrl);
    await prefs.setString(_keyLmStudioModel, model.trim());
    _lmStudioUrl.value = cleanedUrl;
    _lmStudioModel.value = model.trim();
  }
}
