import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/l10n/app_localizations.dart';
import '../domain/app_settings.dart';

/// Where settings are stored. The controller only knows this interface, so the
/// storage can change (for example to SQLite) without touching any screen.
abstract class SettingsRepository {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

/// Stores settings with `shared_preferences`.
class SharedPrefsSettingsRepository implements SettingsRepository {
  static const _languageKey = 'language_code';
  static const _themeKey = 'theme_mode';

  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final language = prefs.getString(_languageKey);
    final theme = prefs.getString(_themeKey);
    return AppSettings(
      languageCode:
          (language != null && AppLocalizations.isSupported(language)) ? language : null,
      themeMode: ThemeMode.values.firstWhere(
        (mode) => mode.name == theme,
        orElse: () => ThemeMode.system,
      ),
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    final language = settings.languageCode;
    if (language == null) {
      await prefs.remove(_languageKey);
    } else {
      await prefs.setString(_languageKey, language);
    }
    await prefs.setString(_themeKey, settings.themeMode.name);
  }
}

/// Keeps settings in memory (tests and previews).
class MemorySettingsRepository implements SettingsRepository {
  MemorySettingsRepository([this._settings = const AppSettings()]);

  AppSettings _settings;

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async => _settings = settings;
}
