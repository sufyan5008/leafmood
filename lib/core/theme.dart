import 'package:flutter/material.dart';

/// Leafmood's "greenhouse" palette: warm cream paper, deep forest green and
/// terracotta, like a sunny windowsill.
class AppColors {
  static const brand = Color(0xFF2F5D46); // forest
  static const brandDeep = Color(0xFF1F4031);
  static const leaf = Color(0xFF6FAF7E); // sage leaf
  static const terracotta = Color(0xFFC8704A);
  static const water = Color(0xFF3A8FC7);
  static const sun = Color(0xFFE9A93A);
  static const cream = Color(0xFFF8F3E8);
  static const paper = Color(0xFFFFFCF5);
  static const ink = Color(0xFF233128);
  static const wood = Color(0xFFB98A5E);
}

/// Deep forest panel used for highlight cards.
const brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF2F5D46), Color(0xFF3E7258)],
);

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.brand,
    brightness: b,
    primary: dark ? const Color(0xFF9CD3AE) : AppColors.brand,
    secondary: AppColors.terracotta,
    surface: dark ? const Color(0xFF161B18) : AppColors.paper,
  );
  final bg = dark ? const Color(0xFF111512) : AppColors.cream;
  final card = dark ? const Color(0xFF1E2520) : AppColors.paper;
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: b);
  final text = base.textTheme.apply(
    bodyColor: dark ? const Color(0xFFE7EFE9) : AppColors.ink,
    displayColor: dark ? const Color(0xFFE7EFE9) : AppColors.ink,
  );

  return base.copyWith(
    scaffoldBackgroundColor: bg,
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.2),
    ),
    cardTheme: CardThemeData(
      elevation: dark ? 0 : 1.5,
      shadowColor: const Color(0xFF6B4E2E).withValues(alpha: 0.18),
      margin: EdgeInsets.zero,
      color: card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF232B25) : const Color(0xFFF1EADB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: dark ? const Color(0xFF9CD3AE) : AppColors.brand,
        foregroundColor: dark ? AppColors.brandDeep : Colors.white,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      backgroundColor: card,
      selectedColor: dark ? const Color(0xFF2C4A3A) : const Color(0xFFDDEBDD),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF2C3530) : AppColors.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.terracotta,
      foregroundColor: Colors.white,
      shape: CircleBorder(),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant.withValues(alpha: 0.4)),
  );
}
