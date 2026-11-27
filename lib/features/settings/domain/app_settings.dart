import 'package:flutter/material.dart';

/// User preferences that survive restarts.
@immutable
class AppSettings {
  const AppSettings({
    this.languageCode,
    this.themeMode = ThemeMode.system,
  });

  /// `null` means "follow the phone's language".
  final String? languageCode;
  final ThemeMode themeMode;

  AppSettings copyWith({
    String? languageCode,
    bool clearLanguage = false,
    ThemeMode? themeMode,
  }) {
    return AppSettings(
      languageCode: clearLanguage ? null : (languageCode ?? this.languageCode),
      themeMode: themeMode ?? this.themeMode,
    );
  }
}
