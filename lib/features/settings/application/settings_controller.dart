import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../reminders/domain/reminder_planner.dart';
import '../data/settings_repository.dart';
import '../domain/app_settings.dart';

/// Holds the language and theme. The whole app listens to it, so changing a
/// value rebuilds `MaterialApp` immediately: no restart, no lost state.
class SettingsController extends ChangeNotifier {
  SettingsController(this._repository);

  final SettingsRepository _repository;

  AppSettings _settings = const AppSettings();
  AppSettings get settings => _settings;

  /// The chosen language, or `null` to follow the phone.
  Locale? get locale {
    final code = _settings.languageCode;
    return code == null ? null : Locale(code);
  }

  ThemeMode get themeMode => _settings.themeMode;
  bool get remindersEnabled => _settings.remindersEnabled;
  int get reminderLeadMinutes => _settings.reminderLeadMinutes;

  /// Set by `main()`: asks Android for the notification permission. It is
  /// called when the student switches reminders on.
  Future<void> Function()? onRemindersEnabled;

  /// The language the app really shows (never null). Also used by code that
  /// runs before `MaterialApp` has resolved the locale.
  Locale get effectiveLocale {
    final code =
        _settings.languageCode ?? PlatformDispatcher.instance.locale.languageCode;
    return Locale(AppLocalizations.isSupported(code) ? code : 'en');
  }

  bool get isRtl => AppLocalizations.isRtl(effectiveLocale.languageCode);

  Future<void> load() async {
    _settings = await _repository.load();
    notifyListeners();
  }

  /// Pass `null` to follow the phone's language.
  Future<void> setLanguage(String? code) async {
    if (code != null && !AppLocalizations.isSupported(code)) return;
    _settings = code == null
        ? _settings.copyWith(clearLanguage: true)
        : _settings.copyWith(languageCode: code);
    notifyListeners(); // the UI switches first, saving happens right after
    await _repository.save(_settings);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _settings = _settings.copyWith(themeMode: mode);
    notifyListeners();
    await _repository.save(_settings);
  }

  Future<void> setRemindersEnabled(bool enabled) async {
    _settings = _settings.copyWith(remindersEnabled: enabled);
    notifyListeners();
    await _repository.save(_settings);
    if (enabled) await onRemindersEnabled?.call();
  }

  /// Only the lead times offered in the settings are accepted.
  Future<void> setReminderLead(int minutes) async {
    if (!ReminderPlanner.leadOptionsMinutes.contains(minutes)) return;
    _settings = _settings.copyWith(reminderLeadMinutes: minutes);
    notifyListeners();
    await _repository.save(_settings);
  }
}
