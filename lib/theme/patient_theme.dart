import 'package:flutter/material.dart';

class PatientTheme {
  static const Color primaryTealStart = Color(0xFF14B8A6);
  static const Color primaryTealEnd = Color(0xFF0F766E);
  static const Color lightTeal = Color(0xFFE0F7F4);
  
  static const Gradient primaryGradient = LinearGradient(
    colors: [primaryTealStart, primaryTealEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const Color sidebarBg = Color(0xFF0F172A);
  static const Color sidebarHover = Color(0xFF1E293B);
  
  static const Gradient sidebarGradient = LinearGradient(
    colors: [Color(0xFF0F172A), Color(0xFF134E4A)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  static const Color pageBg = Color(0xFFF4F7FA); // App Background
  static const Color cardBg = Colors.white;
  static const Color cardBorder = Color(0xFFE6EDF3);
  
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  
  // Semantic Colors for Insights/Dashboard functionality
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);
  static const Color aiAssistant = Color(0xFF8B5CF6);
  static const Color reports = Color(0xFFF97316);
  static const Color error = Color(0xFFEF4444);
}
