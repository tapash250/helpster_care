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
    final semantic = isDark ? HelpsterColors.dark : HelpsterColors.light;
    final scheme =
        ColorScheme.fromSeed(seedColor: _seed, brightness: brightness).copyWith(
          primary: isDark ? semantic.brandTealBright : semantic.brandTeal,
          onPrimary: isDark ? const Color(0xFF05221F) : Colors.white,
          primaryContainer: semantic.brandTealSoft,
          onPrimaryContainer:
              isDark ? semantic.brandTealBright : semantic.brandTeal,
          surface: semantic.canvas,
          onSurface: semantic.ink,
          onSurfaceVariant: semantic.muted,
          surfaceContainerLowest: semantic.canvas,
          surfaceContainerLow: semantic.shell,
          surfaceContainer: semantic.card,
          surfaceContainerHigh: semantic.subcard,
          surfaceContainerHighest: semantic.subcard,
          outline: semantic.borderStrong,
          outlineVariant: semantic.borderSubtle,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: semantic.canvas,
      extensions: <ThemeExtension<dynamic>>[semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: semantic.heroStart,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: semantic.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: semantic.borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: semantic.subcard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: semantic.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: semantic.borderSubtle),
        ),
      ),
    );
  }
}
