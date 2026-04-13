import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldHover = Color(0xFFB8962E);
  static const Color goldLight = Color(0xFFE8BF57);
  static const Color cream = Color(0xFFFEF7E7);
  static const Color sidebarDark = Color(0xFF161616);
  static const Color sidebarMid = Color(0xFF1A1A1A);
  static const Color sidebarDeep = Color(0xFF111111);
  static const Color surface = Color(0xFFFAF7F0);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE8DCC8);
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B6B6B);
  static const Color textMuted = Color(0xFF9A9A9A);
  static const Color statusTodo = Color(0xFF6B7280);
  static const Color statusProgress = Color(0xFF3B82F6);
  static const Color statusReview = Color(0xFFF59E0B);
  static const Color statusDone = Color(0xFF10B981);
  static const Color statusTesting = Color(0xFF8B5CF6);
  static const Color danger = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);
}

class AppTheme {
  static ThemeData get theme {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.gold,
        brightness: Brightness.light,
        surface: AppColors.surface,
      ),
      useMaterial3: true,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.surface,
      textTheme: GoogleFonts.openSansTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.playfairDisplay(
          fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.textPrimary,
        ),
        displayMedium: GoogleFonts.playfairDisplay(
          fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary,
        ),
        displaySmall: GoogleFonts.playfairDisplay(
          fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textPrimary,
        ),
        headlineLarge: GoogleFonts.playfairDisplay(
          fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary,
        ),
        headlineMedium: GoogleFonts.openSans(
          fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary,
        ),
        bodyLarge: GoogleFonts.openSans(
          fontSize: 14, color: AppColors.textPrimary,
        ),
        bodyMedium: GoogleFonts.openSans(
          fontSize: 13, color: AppColors.textSecondary,
        ),
        bodySmall: GoogleFonts.openSans(
          fontSize: 11, color: AppColors.textMuted,
        ),
        labelLarge: GoogleFonts.openSans(
          fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.openSans(fontSize: 14, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.gold, width: 2),
        ),
        labelStyle: GoogleFonts.openSans(color: AppColors.textSecondary, fontSize: 13),
        hintStyle: GoogleFonts.openSans(color: AppColors.textMuted, fontSize: 13),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.cream,
        labelStyle: GoogleFonts.openSans(fontSize: 11, fontWeight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide.none,
      ),
    );
  }
}

class StatusColors {
  static Color forStatus(String status) {
    switch (status.toLowerCase()) {
      case 'todo': return AppColors.statusTodo;
      case 'in_progress': return AppColors.statusProgress;
      case 'review': return AppColors.statusReview;
      case 'done': return AppColors.statusDone;
      case 'testing': return AppColors.statusTesting;
      default: return AppColors.statusTodo;
    }
  }

  static String labelForStatus(String status) {
    switch (status.toLowerCase()) {
      case 'todo': return 'To Do';
      case 'in_progress': return 'In Progress';
      case 'review': return 'Review';
      case 'done': return 'Done';
      case 'testing': return 'Testing';
      default: return status;
    }
  }
}
