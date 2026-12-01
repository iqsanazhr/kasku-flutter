import 'package:flutter/material.dart';

class AppColors {
  // ==========================================
  // GEMINI BLUE ("SAPPHIRE & ICE") COLOR PALETTE
  // ==========================================

  // 1. Gemini Ice Canvas & Surfaces
  static const Color monzoBackground = Color(0xFFF0F4FB); // Soft Gemini Ice Blue
  static const Color monzoSurface = Color(0xFFFFFFFF);    // Crisp Pure White
  static const Color monzoElevated = Color(0xFFE3ECFA);   // Soft Periwinkle
  static const Color monzoBorder = Color(0xFFD6E2F5);     // Cool Blue Border
  static const Color monzoCardBorder = Color(0xFFC8D8F0); // Card Border

  // 2. Hero Card & Accent (Gemini Cobalt -> Indigo)
  static const Color monzoCoral = Color(0xFF1A73E8);      // Gemini Cobalt Blue (Primary Hero/CTA)
  static const Color monzoCoralDark = Color(0xFF0D47A1);  // Deep Sapphire
  static const Color monzoCoralPill = Color(0xFF1557B0);
  static const Color monzoCoralPillLight = Color(0xFFFEF2F2); // Kept soft red for expense badges

  // 3. Deep Space Navy (Back Card & Cash Wallet)
  static const Color monzoNavy = Color(0xFF0F172A);
  static const Color monzoNavyDark = Color(0xFF090E1A);
  static const Color monzoNavyLight = Color(0xFF1E293B);

  // 4. Gemini Interactive Blue (Primary Actions, Tabs, Icons, Pills)
  static const Color monzoTeal = Color(0xFF1A73E8);       // Gemini Cobalt Blue
  static const Color monzoTealLight = Color(0xFFE8F0FE);  // Soft Gemini Blue Tint
  static const Color monzoTealBorder = Color(0xFFAECBFA); // Gemini Pill Border
  static const Color monzoTealDark = Color(0xFF0D47A1);   // Deep Sapphire

  // 5. User Avatar (Deep Sapphire)
  static const Color monzoAvatarBg = Color(0xFF1E3A5F);
  static const Color monzoAvatarText = Color(0xFFFFFFFF);

  // 6. Typography Colors
  static const Color monzoTextPrimary = Color(0xFF0F172A);   // Deep Slate Navy
  static const Color monzoTextSecondary = Color(0xFF526581); // Cool Slate Blue
  static const Color monzoTextTertiary = Color(0xFF8FA0B8);  // Muted Ice Slate

  // 7. Financial Indicators (Semantic)
  static const Color monzoIncomeGreen = Color(0xFF10B981);   // Emerald Green
  static const Color monzoIncomeContainer = Color(0xFFECFDF5);
  static const Color monzoExpenseRed = Color(0xFFEF4444);    // Crimson Red

  // 8. Suggested Actions Card Background
  static const Color monzoActionCardBg = Color(0xFFE8F0FE);

  // 9. Floating Capsule Bottom Bar Accents
  static const Color telegramLightBlue = Color(0xFF1A73E8);
  static const Color telegramInactive = Color(0xFF526581);
  static const Color telegramActivePill = Color(0xFFE8F0FE);
  static const Color telegramBorder = Color(0xFFC8D8F0);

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

  static const LinearGradient monzoCoralGradient = LinearGradient(
    colors: [Color(0xFF1A73E8), Color(0xFF4E6EF2), Color(0xFF6E56CF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient monzoNavyGradient = LinearGradient(
    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
