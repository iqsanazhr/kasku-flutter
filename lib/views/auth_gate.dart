import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../core/theme/app_colors.dart';
import 'login_view.dart';

/// Penjaga halaman berbasis `Obx` (Modul 08 & Modul 13):
/// Otomatis beralih antara `LoginView` dan `authenticatedBuilder` mengikuti
/// perubahan `AuthController.isLoggedIn` tanpa navigasi manual yang bertumpuk.
class AuthGate extends StatelessWidget {
  final WidgetBuilder authenticatedBuilder;

  const AuthGate({
    super.key,
    required this.authenticatedBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();

    return Obx(() {
      if (auth.isRestoringSession) {
        return const Scaffold(
          backgroundColor: AppColors.ceramicBackground,
          body: Center(
            child: CircularProgressIndicator(
              color: AppColors.copilotBlue,
              strokeWidth: 2.6,
            ),
          ),
        );
      }

      if (!auth.isLoggedIn) {
        return const LoginView();
      }

      return authenticatedBuilder(context);
    });
  }
}
