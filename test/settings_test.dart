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

  group('SharedPrefsSettingsRepository', () {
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
