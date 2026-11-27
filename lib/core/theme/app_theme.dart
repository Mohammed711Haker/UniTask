import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Builds the Material 3 themes from [AppPalette].
class AppTheme {
  const AppTheme._();

  /// [tallText] adds a little line height; Arabic script needs more vertical
  /// room than Latin text.
  static ThemeData light({bool tallText = false}) =>
      _build(Brightness.light, AppPalette.light, tallText);

  static ThemeData dark({bool tallText = false}) =>
      _build(Brightness.dark, AppPalette.dark, tallText);

  static ThemeData _build(Brightness brightness, AppPalette p, bool tallText) {
    final scheme = ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: brightness,
    ).copyWith(
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primarySoft,
      onPrimaryContainer: p.onPrimarySoft,
      secondary: p.secondary,
      secondaryContainer: p.secondarySoft,
      surface: p.surface,
      onSurface: p.text,
      onSurfaceVariant: p.textMuted,
      outline: p.line,
      outlineVariant: p.line,
      error: p.danger,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      extensions: [p],
      dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.text,
        contentTextStyle: TextStyle(color: p.background, fontSize: 14),
        actionTextColor: p.primarySoft,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.primarySoft,
        elevation: 0,
        height: 68,
      ),
    );

    if (!tallText) return base;
    return base.copyWith(
      textTheme: base.textTheme.apply(heightFactor: 1.12),
    );
  }
}
