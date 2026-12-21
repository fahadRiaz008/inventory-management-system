import 'package:flutter/material.dart';

class AppColors {
  /// Dark mode flag, flipped by the app shell toggle. Colour getters
  /// below read it so every screen shifts together at once.
  static bool dark = false;

  static const primary = Color(0xFF059669);
  static const primaryDark = Color(0xFF065F46);
  static const accent = Color(0xFF0D9488);
  static Color get background =>
      dark ? const Color(0xFF0B1512) : const Color(0xFFF5F7F6);
  static Color get surface => dark ? const Color(0xFF14211C) : Colors.white;
  static Color get ink =>
      dark ? const Color(0xFFE7F2ED) : const Color(0xFF0C1A17);
  static Color get muted =>
      dark ? const Color(0xFF93A89E) : const Color(0xFF64748B);
  static Color get border =>
      dark ? const Color(0xFF24362E) : const Color(0xFFE3EAE6);
  static const success = Color(0xFF15803D);
  static const warning = Color(0xFFD97706);
  static const danger = Color(0xFFDC2626);
  static const sidebar = Color(0xFF083B30);

  static const heroGradient = LinearGradient(
    colors: [Color(0xFF083B30), Color(0xFF0F5C4A), Color(0xFF0E7A5F)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

ThemeData buildAppTheme({bool dark = false}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  final inkStyle = TextStyle(color: AppColors.ink);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme.copyWith(
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surface,
      surfaceContainerHighest: AppColors.surface,
      onSurfaceVariant: AppColors.muted,
      outlineVariant: AppColors.border,
    ),
    textTheme: TextTheme(
      displayLarge: inkStyle,
      displayMedium: inkStyle,
      displaySmall: inkStyle,
      headlineLarge: inkStyle,
      headlineMedium: inkStyle,
      headlineSmall: inkStyle,
      titleLarge: inkStyle,
      titleMedium: inkStyle,
      titleSmall: inkStyle,
      bodyLarge: inkStyle,
      bodyMedium: inkStyle,
      bodySmall: TextStyle(color: AppColors.muted),
      labelLarge: inkStyle,
      labelMedium: inkStyle,
      labelSmall: TextStyle(color: AppColors.muted),
    ),
    iconTheme: IconThemeData(color: AppColors.muted),
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: 'Roboto',
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 1,
      shadowColor: AppColors.ink.withValues(alpha: 0.07),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: dark ? AppColors.primary : AppColors.ink,
      checkmarkColor: Colors.white,
      showCheckmark: false,
      labelStyle: TextStyle(
        color: AppColors.ink,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      secondaryLabelStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      side: BorderSide(color: AppColors.border),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        side: BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    dialogTheme: DialogThemeData(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: AppColors.ink,
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
      contentTextStyle: TextStyle(color: AppColors.ink, fontSize: 14.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      textStyle: TextStyle(color: AppColors.ink, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(AppColors.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? const Color(0xFF1E332B) : AppColors.sidebar,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(color: AppColors.border),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        selectedBackgroundColor: AppColors.primary,
        selectedForegroundColor: Colors.white,
        side: BorderSide(color: AppColors.border),
      ),
    ),
  );
}
