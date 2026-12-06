import 'package:flutter/material.dart';
import 'app_colors.dart';
/// Holds the app's theme choice. Changing it rebuilds MaterialApp.
class ThemeController extends ChangeNotifier {
  ThemeController._();

  static final ThemeController instance = ThemeController._();

  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;

  void toggle(bool dark) {
    _mode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  // ---------- Light theme ----------

  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          surface: AppColors.surface,
          surfaceContainer: const Color(0xFFF1F5F9),
          surfaceContainerHighest: const Color(0xFFE2E8F0),
          onSurface: AppColors.ink,
          onSurfaceVariant: AppColors.body,
        ),
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.ink,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );

  // ---------- Dark theme (soft slate, easy on the eyes) ----------

  static const _darkBg = Color(0xFF0F172A); // page background
  static const _darkSurface = Color(0xFF1E293B); // cards
  static const _darkSurfaceHigh = Color(0xFF273549); // raised cards
  static const _darkSurfaceHighest = Color(0xFF334155); // inputs, chips
  static const _darkText = Color(0xFFE2E8F0); // main text
  static const _darkMuted = Color(0xFF94A3B8); // secondary text

  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
        ).copyWith(
          surface: _darkSurface,
          surfaceContainer: _darkSurface,
          surfaceContainerHigh: _darkSurfaceHigh,
          surfaceContainerHighest: _darkSurfaceHighest,
          onSurface: _darkText,
          onSurfaceVariant: _darkMuted,
        ),
    scaffoldBackgroundColor: _darkBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: _darkBg,
      foregroundColor: _darkText,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: _darkSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerColor: const Color(0xFF334155),
    iconTheme: const IconThemeData(color: _darkText),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: _darkText),
      bodyMedium: TextStyle(color: _darkText),
      bodySmall: TextStyle(color: _darkMuted),
      titleLarge: TextStyle(color: _darkText),
      titleMedium: TextStyle(color: _darkText),
      labelLarge: TextStyle(color: _darkText),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _darkSurfaceHighest,
      hintStyle: const TextStyle(color: _darkMuted),
      labelStyle: const TextStyle(color: _darkMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: _darkSurface,
      titleTextStyle: const TextStyle(
        color: _darkText,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: const TextStyle(color: _darkMuted, fontSize: 14),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: _darkSurfaceHigh,
      contentTextStyle: TextStyle(color: _darkText),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: _darkSurface,
      indicatorColor: const Color(0xFF1E3A8A),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(color: _darkMuted, fontSize: 12),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.accent : _darkMuted,
      ),
    ),
  );
}
