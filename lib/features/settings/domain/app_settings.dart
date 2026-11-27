import 'package:flutter/material.dart';

import '../../reminders/domain/reminder_planner.dart';

/// User preferences that survive restarts.
@immutable
class AppSettings {
  const AppSettings({
    this.languageCode,
    this.themeMode = ThemeMode.system,
    this.remindersEnabled = true,
    this.reminderLeadMinutes = ReminderPlanner.defaultLeadMinutes,
  });

  /// `null` means "follow the phone's language".
  final String? languageCode;
  final ThemeMode themeMode;

  /// Whether a notification is shown before a task is due.
  final bool remindersEnabled;

  /// How long before the deadline the notification appears (minutes).
  final int reminderLeadMinutes;

  AppSettings copyWith({
    String? languageCode,
    bool clearLanguage = false,
    ThemeMode? themeMode,
    bool? remindersEnabled,
    int? reminderLeadMinutes,
  }) {
    return AppSettings(
      languageCode: clearLanguage ? null : (languageCode ?? this.languageCode),
      themeMode: themeMode ?? this.themeMode,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderLeadMinutes: reminderLeadMinutes ?? this.reminderLeadMinutes,
    );
  }
}
