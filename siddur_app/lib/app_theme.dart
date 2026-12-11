import 'package:flutter/material.dart';

/// פלטת צבעים קלאסית וחמה בסגנון סידור חב״ד מודפס (קלף, דיו אספרסו וברונזה).
class AppTheme {
  AppTheme._();

  static const Color bgParchment = Color(0xFFFBF8F3);
  static const Color appBarParchment = Color(0xFFF5EFE6);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color sandCard = Color(0xFFF3ECE1);
  static const Color softFill = Color(0xFFF3ECE2);
  static const Color borderWarm = Color(0xFFE5DDD0);
  static const Color borderSand = Color(0xFFDDD1C0);
  static const Color borderAccent = Color(0xFFCBB69B);

  static const Color inkPrimary = Color(0xFF2E241E);
  static const Color inkSecondary = Color(0xFF75675B);
  static const Color inkMuted = Color(0xFF9B8E82);

  static const Color accentLeather = Color(0xFF8C6D58);
  static const Color accentGold = Color(0xFFA68452);

  static const Color shadeBoundaryGray = Color(0xFF8F8B84);

  static ThemeData buildTheme() {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: bgParchment,
      primaryColor: inkPrimary,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accentLeather,
        primary: inkPrimary,
        secondary: accentLeather,
        surface: bgParchment,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: appBarParchment,
        foregroundColor: inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: Border(
          bottom: BorderSide(color: borderWarm, width: 1),
        ),
        titleTextStyle: TextStyle(
          color: inkPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: borderWarm,
        thickness: 1,
        space: 1,
      ),
      fontFamily: 'SF Pro Display',
    );
  }
}
