import 'package:flutter/material.dart';

/// Every color of the app lives here. Widgets read it with `context.palette`
/// and never hard-code colors, so light and dark mode stay consistent.
///
/// Light mode: mint-tinted white with a calm teal primary and a soft green
/// secondary. Dark mode: deep teal-grey (never pure black) with lighter
/// accents, which is easier on the eyes at night.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.secondary,
    required this.secondarySoft,
    required this.text,
    required this.textMuted,
    required this.line,
    required this.success,
    required this.warning,
    required this.danger,
    required this.subjectColors,
  });

  final Color background; // page
  final Color surface; // cards, sheets
  final Color surfaceAlt; // subtle fills (chips, inputs)
  final Color primary;
  final Color onPrimary;
  final Color primarySoft; // tinted container behind primary content
  final Color onPrimarySoft;
  final Color secondary;
  final Color secondarySoft;
  final Color text;
  final Color textMuted;
  final Color line; // hairlines and outlines
  final Color success;
  final Color warning;
  final Color danger;

  /// Pastel colors used to tell subjects apart.
  final List<Color> subjectColors;

  static const AppPalette light = AppPalette(
    background: Color(0xFFF3F8F7),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEAF3F2),
    primary: Color(0xFF2F7F8C),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFD5EDF0),
    onPrimarySoft: Color(0xFF1D5560),
    secondary: Color(0xFF4FA583),
    secondarySoft: Color(0xFFDDF2E8),
    text: Color(0xFF1E2B2D),
    textMuted: Color(0xFF566E70),
    line: Color(0xFFD3E3E0),
    success: Color(0xFF2E8B5E),
    warning: Color(0xFFB7791F),
    danger: Color(0xFFC94C4C),
    subjectColors: [
      Color(0xFF8EC5E8), // sky
      Color(0xFF9ED8C0), // mint
      Color(0xFFF2C6A0), // peach
      Color(0xFFC9B8E8), // lavender
      Color(0xFFF2B8C6), // rose
      Color(0xFFD6E39A), // lime
    ],
  );

  static const AppPalette dark = AppPalette(
    background: Color(0xFF0E1A1C),
    surface: Color(0xFF15262A),
    surfaceAlt: Color(0xFF1C3338),
    primary: Color(0xFF7CC4D0),
    onPrimary: Color(0xFF0A2328),
    primarySoft: Color(0xFF21474F),
    onPrimarySoft: Color(0xFFCBEFF4),
    secondary: Color(0xFF7FCDAA),
    secondarySoft: Color(0xFF1F4A3B),
    text: Color(0xFFE5F1F0),
    textMuted: Color(0xFF9AB3B5),
    line: Color(0xFF2A4244),
    success: Color(0xFF7ED3A4),
    warning: Color(0xFFF0C36B),
    danger: Color(0xFFF28B8B),
    subjectColors: [
      Color(0xFF6FA8CC),
      Color(0xFF6FB89C),
      Color(0xFFD6A27A),
      Color(0xFFA996CC),
      Color(0xFFD291A2),
      Color(0xFFB2C275),
    ],
  );

  Color subjectColor(int index) => subjectColors[index.abs() % subjectColors.length];

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? onPrimarySoft,
    Color? secondary,
    Color? secondarySoft,
    Color? text,
    Color? textMuted,
    Color? line,
    Color? success,
    Color? warning,
    Color? danger,
    List<Color>? subjectColors,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimarySoft: onPrimarySoft ?? this.onPrimarySoft,
      secondary: secondary ?? this.secondary,
      secondarySoft: secondarySoft ?? this.secondarySoft,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      line: line ?? this.line,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      subjectColors: subjectColors ?? this.subjectColors,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceAlt: mix(surfaceAlt, other.surfaceAlt),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      primarySoft: mix(primarySoft, other.primarySoft),
      onPrimarySoft: mix(onPrimarySoft, other.onPrimarySoft),
      secondary: mix(secondary, other.secondary),
      secondarySoft: mix(secondarySoft, other.secondarySoft),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      line: mix(line, other.line),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      danger: mix(danger, other.danger),
      subjectColors: t < 0.5 ? subjectColors : other.subjectColors,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
