import 'package:flutter/material.dart';

class EmilCurves {
  /// Strong ease-out for responsive UI interactions (buttons, tooltips, toasts)
  static const Curve easeOut = Cubic(0.23, 1.0, 0.32, 1.0);

  /// iOS / Copilot Money production fluid drawer & card curve
  static const Curve iosDrawer = Cubic(0.32, 0.72, 0.0, 1.0);

  /// Strong ease-in-out for on-screen morphing/movement
  static const Curve easeInOut = Cubic(0.77, 0.0, 0.175, 1.0);
}

class AppColors {
  // ==========================================
  // COPILOT MONEY x GEMINI BLUE DESIGN TOKENS
  // Extracted directly from copilot.money CSS & iOS
  // ==========================================

  // 1. Ultra-Clean Canvas & Surfaces
  static const Color monzoBackground = Color(0xFFF9FAFC); // Copilot near-white cool canvas
  static const Color monzoSurface = Color(0xFFFFFFFF);    // Pure ceramic white card
  static const Color monzoElevated = Color(0xFFF3F5F9);   // Soft neutral pill / segmented bg
  static const Color monzoBorder = Color(0x14143352);     // 0.5-1px hairline rgba(20,51,82,0.08)
  static const Color monzoCardBorder = Color(0x1A143352); // Subtle 10% marine navy border

  // 2. Signature Copilot Blue & Atmospheric Header
  static const Color copilotBlue = Color(0xFF437CEF);        // --blue-primary
  static const Color copilotBlueTop = Color(0xFF2A5BC4);     // Header top deep cobalt
  static const Color copilotBlueMid = Color(0xFF3B67C0);     // Header mid cobalt
  static const Color copilotBlueSky = Color(0xFF6D9DF8);     // Highlight sky blue
  static const Color copilotBlueSoft = Color(0xFFEDF3FF);    // Soft blue pill container (APPROVE)
  static const Color copilotBlueBorder = Color(0xFFC7DAFE);  // Soft blue pill border

  // Primary & Hero Aliases
  static const Color monzoCoral = copilotBlue;
  static const Color monzoCoralDark = copilotBlueTop;
  static const Color monzoCoralPill = Color(0xFF2A5BC4);
  static const Color monzoCoralPillLight = Color(0xFFFEF2F0); // Soft alert red container

  // 3. Deep Marine Navy (--primary: #143352)
  static const Color monzoNavy = Color(0xFF143352);
  static const Color monzoNavyDark = Color(0xFF0C2036);
  static const Color monzoNavyLight = Color(0xFF1E446B);

  // 4. Interactive Primary Accent
  static const Color monzoTeal = copilotBlue;
  static const Color monzoTealLight = copilotBlueSoft;
  static const Color monzoTealBorder = copilotBlueBorder;
  static const Color monzoTealDark = copilotBlueTop;

  // 5. User Avatar
  static const Color monzoAvatarBg = Color(0xFF143352);
  static const Color monzoAvatarText = Color(0xFFFFFFFF);

  // 6. Typography Colors (Never harsh #000000)
  static const Color monzoTextPrimary = Color(0xFF143352);   // --primary
  static const Color monzoTextSecondary = Color(0xFF677B92); // ~70% #143352
  static const Color monzoTextTertiary = Color(0xFF8B95AC);  // Section header / muted label

  // 7. Financial Indicators (Copilot Money Semantic)
  static const Color monzoIncomeGreen = Color(0xFF00A846);   // Under budget / Income green
  static const Color monzoIncomeContainer = Color(0xFFEAF9F0);
  static const Color monzoExpenseRed = Color(0xFFE04F33);    // Over budget / Expense coral-red
  static const Color copilotAmber = Color(0xFFF58000);       // Mid-budget warning ring

  // 8. Action Card & Bottom Bar
  static const Color monzoActionCardBg = Color(0xFFF4F8FE);
  static const Color telegramLightBlue = copilotBlue;
  static const Color telegramInactive = Color(0xFF8B95AC);
  static const Color telegramActivePill = copilotBlueSoft;
  static const Color telegramBorder = Color(0x1A143352);

  // System Aliases
  static const Color ceramicBackground = monzoBackground;
  static const Color pureWhiteSurface = monzoSurface;
  static const Color elevatedSurface = monzoElevated;
  static const Color subtleBorder = monzoBorder;
  static const Color textPrimary = monzoTextPrimary;
  static const Color textSecondary = monzoTextSecondary;
  static const Color textTertiary = monzoTextTertiary;
  static const Color brandPrimary = monzoTeal;
  static const Color brandPrimaryDark = monzoTealDark;
  static const Color incomeGreen = monzoIncomeGreen;
  static const Color incomeGreenContainer = monzoIncomeContainer;
  static const Color expenseRed = monzoExpenseRed;
  static const Color expenseRedContainer = monzoCoralPillLight;

  /// Copilot Money signature button & hero card cobalt gradient
  static const LinearGradient monzoCoralGradient = LinearGradient(
    colors: [Color(0xFF2A5BC4), Color(0xFF437CEF), Color(0xFF6596F8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Atmospheric blue-to-white vertical fade header (Copilot Money iOS)
  static const LinearGradient copilotAtmosphericHeader = LinearGradient(
    colors: [
      Color(0xFF2A5BC4),
      Color(0xFF3E6FD4),
      Color(0xFF6B99F2),
      Color(0xFFF9FAFC),
    ],
    stops: [0.0, 0.42, 0.72, 1.0],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient monzoNavyGradient = LinearGradient(
    colors: [Color(0xFF143352), Color(0xFF0C2036)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Multi-layer blue-tinted glass shadow (measured from copilot.money CSS)
  static List<BoxShadow> get copilotCardShadow => const [
        BoxShadow(
          color: Color(0x0F143352),
          blurRadius: 3,
          offset: Offset(0, 1),
        ),
        BoxShadow(
          color: Color(0x12143352),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
        BoxShadow(
          color: Color(0x14437CEF),
          blurRadius: 32,
          spreadRadius: -4,
          offset: Offset(0, 14),
        ),
      ];

  /// Continuous Apple/Copilot Squircle shape (superellipse approximation)
  static ContinuousRectangleBorder squircle(double radius, {BorderSide side = BorderSide.none}) {
    return ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(radius * 2.1),
      side: side,
    );
  }
}
