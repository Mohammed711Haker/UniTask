import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../reminders/domain/reminder_planner.dart';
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
  static const _remindersKey = 'reminders_enabled';
  static const _leadKey = 'reminder_lead_minutes';

  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final language = prefs.getString(_languageKey);
    final theme = prefs.getString(_themeKey);
    final lead = prefs.getInt(_leadKey);
    return AppSettings(
      languageCode:
          (language != null && AppLocalizations.isSupported(language)) ? language : null,
      themeMode: ThemeMode.values.firstWhere(
        (mode) => mode.name == theme,
        orElse: () => ThemeMode.system,
      ),
      remindersEnabled: prefs.getBool(_remindersKey) ?? true,
      reminderLeadMinutes: (lead != null &&
              ReminderPlanner.leadOptionsMinutes.contains(lead))
          ? lead
          : ReminderPlanner.defaultLeadMinutes,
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
    await prefs.setBool(_remindersKey, settings.remindersEnabled);
    await prefs.setInt(_leadKey, settings.reminderLeadMinutes);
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
