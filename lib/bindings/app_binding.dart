import 'package:get/get.dart';
import '../controllers/ai_insights_controller.dart';
import '../controllers/auth_controller.dart';
import '../controllers/currency_controller.dart';
import '../controllers/kasku_controller.dart';
import '../data/local/kasku_database.dart';
import '../data/local/kasku_local_data_source.dart';
import '../data/preferences/ai_preferences.dart';
import '../data/preferences/user_preferences.dart';
import '../data/remote/ai_service.dart';
import '../data/remote/supabase_auth_service.dart';
import '../data/remote/supabase_remote_data_source.dart';
import '../data/repository/kasku_repository.dart';

/// Dependency Injection GetX terpusat (Modul 08 & Modul 13).
class AppBinding extends Bindings {
  final UserPreferences userPreferences;
  final AiPreferences aiPreferences;
  final KasKuRepository repository;
  final AuthService authService;
  final AiService aiService;

  AppBinding({
    required this.userPreferences,
    required this.aiPreferences,
    required this.repository,
    required this.authService,
    required this.aiService,
  });

  factory AppBinding.createDefault({
    required UserPreferences userPreferences,
    required AiPreferences aiPreferences,
  }) {
    final localDs = SqliteKasKuLocalDataSource(KasKuDatabase.instance);
    final remoteDs = SupabaseKasKuRemoteDataSource();
    final repository = KasKuRepository(
      localDataSource: localDs,
      remoteDataSource: remoteDs,
    );
    return AppBinding(
      userPreferences: userPreferences,
      aiPreferences: aiPreferences,
      repository: repository,
      authService: SupabaseAuthService(),
      aiService: AiService(),
    );
  }

  @override
  void dependencies() {
    Get.put<UserPreferences>(userPreferences, permanent: true);
    Get.put<AiPreferences>(aiPreferences, permanent: true);
    Get.put<KasKuRepository>(repository, permanent: true);
    Get.put<AuthService>(authService, permanent: true);
    Get.put<AiService>(aiService, permanent: true);

    final kaskuCtrl = Get.put<KasKuController>(
      KasKuController(repository),
      permanent: true,
    );

    Get.put<AuthController>(
      AuthController(
        authService: authService,
        onAuthenticated: () async {
          final profile = authService.currentUser;
          if (profile != null &&
              profile.fullName.isNotEmpty &&
              userPreferences.userName.isEmpty) {
            await userPreferences.saveUserName(profile.fullName);
          }
          await kaskuCtrl.init(syncRemote: true);
        },
        onLoggedOut: () async {
          await kaskuCtrl.clearLocalCache();
        },
      ),
      permanent: true,
    );

    Get.put<CurrencyController>(CurrencyController(), permanent: true);

    Get.put<AiInsightsController>(
      AiInsightsController(
        kaskuController: kaskuCtrl,
        aiService: aiService,
        aiPreferences: aiPreferences,
      ),
      permanent: true,
    );
  }
}
