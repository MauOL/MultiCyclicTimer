import 'package:flutter/material.dart';

/// Tema configurable (Material 3) con paleta de acentos y modo claro/oscuro.
class AppTheme {
  // Paleta de accents disponibles para el usuario.
  static const Map<String, Color> seeds = <String, Color>{
    'blue': Color(0xFF2196F3),
    'pink': Color(0xFFE91E63),
    'green': Color(0xFF4CAF50),
    'purple': Color(0xFF7C4DFF),
    'orange': Color(0xFFFF9800),
  };

  static const Color defaultSeed = Color(0xFF7C4DFF);

  // Fondos concretos (no derivados del seed) para mantener el look.
  static const Color _darkBg = Color(0xFF0B0B12);
  static const Color _darkNav = Color(0xFF12121B);
  static const Color _lightBg = Color(0xFFF6F6FB);
  static const Color _lightNav = Color(0xFFECECF4);

  static ThemeData build({
    required Color seedColor,
    required bool dark,
  }) {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: dark ? Brightness.dark : Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? _darkBg : _lightBg,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: dark ? Colors.white : scheme.onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          side: BorderSide(color: scheme.outline.withValues(alpha: 0.5)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? _darkNav : _lightNav,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}