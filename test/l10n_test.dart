import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unitask/core/l10n/app_localizations.dart';
import 'package:unitask/core/l10n/strings_ar.dart';
import 'package:unitask/core/l10n/strings_en.dart';
import 'package:unitask/core/l10n/strings_id.dart';

Set<String> _placeholders(String value) => RegExp(r'\{(\w+)\}')
    .allMatches(value)
    .map((match) => match.group(1)!)
    .toSet();

void main() {
  final others = {'id': stringsId, 'ar': stringsAr};

  for (final entry in others.entries) {
    group('${entry.key} translations', () {
      test('have exactly the same keys as English', () {
        final missing = stringsEn.keys.toSet().difference(entry.value.keys.toSet());
        final extra = entry.value.keys.toSet().difference(stringsEn.keys.toSet());
        expect(missing, isEmpty, reason: 'missing keys');
        expect(extra, isEmpty, reason: 'unknown keys');
      });

      test('use the same placeholders as English', () {
        for (final key in stringsEn.keys) {
          expect(
            _placeholders(entry.value[key] ?? ''),
            _placeholders(stringsEn[key]!),
            reason: 'placeholders differ for "$key"',
          );
        }
      });

      test('have no empty values', () {
        for (final value in entry.value.values) {
          expect(value.trim(), isNotEmpty);
        }
      });
    });
  }

  group('AppLocalizations', () {
    const en = AppLocalizations(Locale('en'));
    const ar = AppLocalizations(Locale('ar'));

    test('replaces placeholders and picks the plural form', () {
      expect(en.plural('summary_left', 1), '1 task left');
      expect(en.plural('summary_left', 3), '3 tasks left');
    });

    test('unknown keys return the key, unknown languages use English', () {
      expect(en.tr('does_not_exist'), 'does_not_exist');
      expect(const AppLocalizations(Locale('fr')).tr('nav_tasks'), 'Tasks');
    });

    test('Arabic is right-to-left, English is not', () {
      expect(ar.rtl, isTrue);
      expect(en.rtl, isFalse);
      expect(AppLocalizations.isRtl('ar'), isTrue);
      expect(AppLocalizations.isRtl('id'), isFalse);
    });
  });
}
