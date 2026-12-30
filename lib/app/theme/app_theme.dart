import 'package:material_ui/material_ui.dart';

import 'radius.dart';
import 'theme_extensions.dart';

/// Centralized Material 3 theme for Helpster Care v2.0.0.
///
/// Uses Material 3 exclusively with semantic [HelpsterColors] tokens.
class AppTheme {
  const AppTheme._();

  static const Color _seed = Color(0xFF0E7C7B);

  /// Light theme (Alabaster & Sea-Glass Clinical Palette).
  static ThemeData get light => _build(Brightness.light);

  /// Dark theme (Forest Emerald & Luminous Amber Palette).
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(seedColor: _seed, brightness: brightness).copyWith(
          surface: isDark ? const Color(0xFF062825) : const Color(0xFFF3F7F6),
        );
    final semantic = isDark ? HelpsterColors.dark : HelpsterColors.light;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: <ThemeExtension<dynamic>>[semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: semantic.borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    );
  }
}
