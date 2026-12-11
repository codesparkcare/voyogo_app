import 'package:flutter/material.dart';

class AppColors {
  // Exact Voyogo Website Brand Colors
  static const Color headerNavy = Color(0xFF071A36);      // Deep Website Header Navy
  static const Color headerNavyLight = Color(0xFF0D2C59); // Gradient Navy
  static const Color topBarGreen = Color(0xFF4D8A1C);     // Top 24x7 Support Strip Green
  static const Color topBarGreenDark = Color(0xFF386814); // Deep Green Gradient Top
  static const Color primaryGreen = Color(0xFF68B628);    // Voyogo CTA Button Green
  static const Color primaryGreenDark = Color(0xFF52941C);// Hover / Pressed Green
  static const Color limeAccent = Color(0xFF8FD12A);      // "Lowest Airfares" Lime Highlight
  
  // Header Gradients
  static const LinearGradient topBarGradient = LinearGradient(
    colors: [topBarGreenDark, topBarGreen],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient headerNavyGradient = LinearGradient(
    colors: [headerNavy, headerNavyLight],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  // Backwards compatibility aliases
  static const Color primary = Color(0xFF071A36);
  static const Color secondary = Color(0xFF68B628);
  static const Color accent = Color(0xFF8FD12A);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  // Backgrounds & Surfaces
  static const Color background = Color(0xFFF1F5F9);
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF8FAFC);
  static const Color inputBorder = Color(0xFFE2E8F0);
  
  // Text Colors
  static const Color textDark = Color(0xFF0F172A);
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFF1F5F9);
}
