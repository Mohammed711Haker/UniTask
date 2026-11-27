import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unitask/features/settings/application/settings_controller.dart';
import 'package:unitask/features/settings/data/settings_repository.dart';
import 'package:unitask/features/settings/domain/app_settings.dart';

void main() {
  group('SettingsController', () {
    test('starts on the system language and theme', () {
      final controller = SettingsController(MemorySettingsRepository());
      expect(controller.locale, isNull);
      expect(controller.themeMode, ThemeMode.system);
    });

    test('changing the language notifies listeners and is saved', () async {
      final repository = MemorySettingsRepository();
      final controller = SettingsController(repository);
      var notified = 0;
      controller.addListener(() => notified++);

      await controller.setLanguage('ar');

      expect(controller.locale, const Locale('ar'));
      expect(controller.isRtl, isTrue);
      expect(notified, greaterThan(0));
      expect((await repository.load()).languageCode, 'ar');
    });

    test('null returns to the system language', () async {
      final controller = SettingsController(
        MemorySettingsRepository(const AppSettings(languageCode: 'id')),
      );
      await controller.load();
      expect(controller.locale, const Locale('id'));
      await controller.setLanguage(null);
      expect(controller.locale, isNull);
    });

    test('unsupported languages are ignored', () async {
      final controller = SettingsController(MemorySettingsRepository());
      await controller.setLanguage('fr');
      expect(controller.locale, isNull);
    });

    test('theme mode is changed and saved', () async {
      final repository = MemorySettingsRepository();
      final controller = SettingsController(repository);
      await controller.setThemeMode(ThemeMode.dark);
      expect(controller.themeMode, ThemeMode.dark);
      expect((await repository.load()).themeMode, ThemeMode.dark);
    });
  });

  group('reminder settings', () {
    test('are on by default with a one-hour lead time', () {
      final controller = SettingsController(MemorySettingsRepository());
      expect(controller.remindersEnabled, isTrue);
      expect(controller.reminderLeadMinutes, 60);
    });

    test('switching on asks for the notification permission', () async {
      final controller = SettingsController(MemorySettingsRepository());
      var asked = 0;
      controller.onRemindersEnabled = () async => asked++;

      await controller.setRemindersEnabled(false);
      expect(controller.remindersEnabled, isFalse);
      expect(asked, 0);

      await controller.setRemindersEnabled(true);
      expect(asked, 1);
    });

    test('only the offered lead times are accepted', () async {
      final repository = MemorySettingsRepository();
      final controller = SettingsController(repository);
      await controller.setReminderLead(1440);
      expect(controller.reminderLeadMinutes, 1440);
      await controller.setReminderLead(7);
      expect(controller.reminderLeadMinutes, 1440);
      expect((await repository.load()).reminderLeadMinutes, 1440);
    });
  });

  group('SharedPrefsSettingsRepository', () {
    test('round trip keeps the reminder settings', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = SharedPrefsSettingsRepository();
      await repository.save(
        const AppSettings(remindersEnabled: false, reminderLeadMinutes: 15),
      );
      final loaded = await repository.load();
      expect(loaded.remindersEnabled, isFalse);
      expect(loaded.reminderLeadMinutes, 15);
    });

    test('an invalid stored lead time falls back to one hour', () async {
      SharedPreferences.setMockInitialValues({'reminder_lead_minutes': 7});
      expect((await SharedPrefsSettingsRepository().load()).reminderLeadMinutes, 60);
    });

    test('round trip keeps language and theme', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = SharedPrefsSettingsRepository();
      await repository.save(
        const AppSettings(languageCode: 'ar', themeMode: ThemeMode.dark),
      );
      final loaded = await repository.load();
      expect(loaded.languageCode, 'ar');
      expect(loaded.themeMode, ThemeMode.dark);
    });

    test('clearing the language removes it', () async {
      SharedPreferences.setMockInitialValues({'language_code': 'id'});
      final repository = SharedPrefsSettingsRepository();
      await repository.save(const AppSettings());
      expect((await repository.load()).languageCode, isNull);
    });

    test('invalid stored values fall back to defaults', () async {
      SharedPreferences.setMockInitialValues({
        'language_code': 'xx',
        'theme_mode': 'neon',
      });
      final loaded = await SharedPrefsSettingsRepository().load();
      expect(loaded.languageCode, isNull);
      expect(loaded.themeMode, ThemeMode.system);
    });
  });
}
