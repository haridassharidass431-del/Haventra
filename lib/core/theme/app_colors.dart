import 'package:flutter/material.dart';

/// App-wide color palette tailored for Haventra Wedding Planner.
/// Royal red brand palette with warm ivory surfaces and royal gold accents.
class AppColors {
  AppColors._();

  // Brand
  static const Color primaryRed = Color(0xFF8B1728);
  static const Color darkRed = Color(0xFF65101D);
  static const Color burgundy = Color(0xFF701623);
  static const Color redLight = Color(0xFFB64254);
  static const Color redTint = Color(0xFFFBEAEC);
  static const Color redOverlay = Color(0x1A8B1728);

  // Royal Gold Accents
  static const Color royalGold = Color(0xFFD4AF37);
  static const Color brightGold = Color(0xFFE5C762);
  static const Color deepGold = Color(0xFF9A7419);
  static const Color softChampagne = Color(0xFFF7EECF);
  static const Color goldBorder = Color(0xFFE8D58E);

  // Ivory & Cream Backgrounds
  static const Color ivoryBackground = Color(0xFFFAF8F4);
  static const Color warmCream = Color(0xFFF6EFE7);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color cardSurfaceTint = Color(0xFFFAF7F0);
  static const Color borderLight = Color(0xFFE8DED7);

  // Text & Typography
  static const Color textPrimary = Color(0xFF242124);
  static const Color textSecondary = Color(0xFF5D5659);
  static const Color textMuted = Color(0xFF756D70);
  static const Color textOnDark = Color(0xFFFFFFFF);
  static const Color textOnGold = Color(0xFF242124);

  // Status & Utility
  static const Color success = Color(0xFF2E7D32);
  static const Color error = Color(0xFFC62828);
  static const Color warning = Color(0xFFEF6C00);
  static const Color ratingStar = Color(0xFFE5A110);

  // Brand Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryRed, burgundy],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [darkRed, primaryRed, burgundy],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [royalGold, brightGold, deepGold],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardFoilGradient = LinearGradient(
    colors: [Colors.white, Color(0xFFFAF6EE)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Backward-compatible aliases for existing widgets.
  static const Color primaryPlum = primaryRed;
  static const Color darkPlum = darkRed;
  static const Color plumLight = redLight;
  static const Color plumTint = redTint;
  static const Color plumOverlay = redOverlay;
  static const Color secondaryPurple = royalGold;
  static const LinearGradient plumGradient = primaryGradient;
  static const LinearGradient heroPlumGradient = heroGradient;
}
