import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'strings_ar.dart';
import 'strings_en.dart';
import 'strings_id.dart';

/// Lightweight, dependency-free localization for English, Indonesian and
/// Arabic. Strings are plain maps, so a missing key is caught by a unit test
/// instead of at runtime.
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  /// English first: it is the fallback when the phone uses another language.
  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('id'),
    Locale('ar'),
  ];

  /// Languages written right to left.
  static const Set<String> rtlLanguages = {'ar', 'he', 'fa', 'ur'};

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const Map<String, Map<String, String>> tables = {
    'en': stringsEn,
    'id': stringsId,
    'ar': stringsAr,
  };

  static bool isSupported(String code) => tables.containsKey(code);

  static bool isRtl(String code) => rtlLanguages.contains(code);

  static AppLocalizations of(BuildContext context) {
    final result =
        Localizations.of<AppLocalizations>(context, AppLocalizations);
    assert(result != null, 'AppLocalizations not found in the widget tree');
    return result!;
  }

  /// Language code actually used (falls back to English).
  String get languageCode =>
      tables.containsKey(locale.languageCode) ? locale.languageCode : 'en';

  bool get rtl => isRtl(languageCode);

  /// Translates [key]. Placeholders such as `{n}` are replaced by [params].
  String tr(String key, [Map<String, Object?> params = const {}]) {
    var value = tables[languageCode]![key] ?? stringsEn[key] ?? key;
    params.forEach((name, replacement) {
      value = value.replaceAll('{$name}', '${replacement ?? ''}');
    });
    return value;
  }

  /// Picks `<key>_one` or `<key>_other` and fills `{n}` with [count].
  String plural(String key, int count, [Map<String, Object?> params = const {}]) {
    final table = tables[languageCode]!;
    final oneKey = '${key}_one';
    final resolved =
        (count == 1 && table.containsKey(oneKey)) ? oneKey : '${key}_other';
    return tr(resolved, {...params, 'n': number(count)});
  }

  /// Locale-aware number (Arabic-Indic digits for Arabic).
  String number(int value) =>
      NumberFormat.decimalPattern(languageCode).format(value);

  String formatDate(DateTime value) =>
      DateFormat.MMMEd(languageCode).format(value);

  String formatLongDate(DateTime value) =>
      DateFormat.MMMMEEEEd(languageCode).format(value);

  String formatTime(DateTime value) => DateFormat.Hm(languageCode).format(value);
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.isSupported(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
