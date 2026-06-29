import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminTheme {
  // Global Color Palette (Premium ERP System)
  static const Color primary = Color(0xFF0F172A); // Slate Dark
  static const Color secondary = Color(0xFF334155); // Slate Medium
  static const Color sidebarBg = Color(0xFFF8FAFC);
  
  // Background Colors
  static const Color bgStart = Color(0xFFF8FAFC);
  static const Color bgEnd = Color(0xFFF8FAFC);
  static const Color bgSoft = Color(0xFFF8FAFC);
  static const Color cardBg = Color(0xFFFFFFFF);
  
  // Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  
  // Text Colors
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color captionText = Color(0xFF64748B);
  
  // Border Color
  static const Color border = Color(0xFFE2E8F0);
  
  // Button Colors
  static const Color btnPrimary = Color(0xFF0F172A);
  static const Color btnPrimaryHover = Color(0xFF1E293B);
  static const Color btnSecondary = Color(0xFFF1F5F9);
  
  static const gradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Border Radius
  static BorderRadius get defaultRadius => BorderRadius.circular(16);
  static BorderRadius get largeRadius => BorderRadius.circular(24);

  // Text Styles (Inter or Poppins)
  static TextStyle get heading => GoogleFonts.inter(
        color: textPrimary,
        fontWeight: FontWeight.bold,
        fontSize: 24,
      );

  static TextStyle get title => GoogleFonts.inter(
        color: textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 18,
      );

  static TextStyle get body => GoogleFonts.inter(
        color: textPrimary,
        fontWeight: FontWeight.normal,
        fontSize: 14,
      );

  static TextStyle get caption => GoogleFonts.inter(
        color: captionText,
        fontWeight: FontWeight.w500,
        fontSize: 12,
      );

  // Box Decorations
  static BoxDecoration get cardDecoration => BoxDecoration(
        color: cardBg,
        borderRadius: defaultRadius,
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      );

  static BoxDecoration get glassDecoration => BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: defaultRadius,
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      );

  static BoxDecoration get gradientCardDecoration => BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: defaultRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      );

  static BoxDecoration get primaryGradientDecoration => BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: defaultRadius,
      );
}
