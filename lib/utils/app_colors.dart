import 'package:flutter/material.dart';

class AppColors {
  // Brand / healthcare palette (as requested)
  static const Color primaryGreen = Color(0xFF14B8A6); // Medical Green
  static const Color secondaryTeal = Color(0xFF0F766E); // Soft Teal

  static const Color backgroundSoftWhite = Color(0xFFF8FAFC);

  static const Color textDark = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);

  static const Color mintHighlight = Color(0xFFE6FFFA);

  static const List<Color> brandGradientColors = [primaryGreen, secondaryTeal];

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: brandGradientColors,
  );

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF14B8A6),
      Color(0xFF0F766E),
      Color(0xFF0B5D56),
    ],
  );
}

