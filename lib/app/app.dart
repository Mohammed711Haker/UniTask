import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_theme.dart';
import '../features/settings/application/settings_controller.dart';
import '../features/tasks/application/tasks_controller.dart';
import '../shell/home_shell.dart';
import 'app_scope.dart';

class UniTaskApp extends StatelessWidget {
  const UniTaskApp({super.key, required this.settings, required this.tasks});

  final SettingsController settings;
  final TasksController tasks;

  /// Chooses the app language: an exact match, else English.
  static Locale _resolveLocale(Locale? locale, Iterable<Locale> supported) {
    if (locale != null) {
      for (final candidate in supported) {
        if (candidate.languageCode == locale.languageCode) return candidate;
      }
    }
    return supported.first;
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      controller: settings,
      child: TasksScope(
        controller: tasks,
        // Rebuilds MaterialApp when the language or theme changes.
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) {
            final arabic = (settings.locale ?? PlatformDispatcher.instance.locale)
                    .languageCode ==
                'ar';
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              onGenerateTitle: (context) => context.l10n.tr('app_name'),
              theme: AppTheme.light(tallText: arabic),
              darkTheme: AppTheme.dark(tallText: arabic),
              themeMode: settings.themeMode,
              locale: settings.locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              localeResolutionCallback: _resolveLocale,
              builder: (context, child) {
                final palette = context.palette;
                final dark = Theme.of(context).brightness == Brightness.dark;
                final icons = dark ? Brightness.light : Brightness.dark;
                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness: icons,
                    systemNavigationBarColor: palette.background,
                    systemNavigationBarIconBrightness: icons,
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: const HomeShell(),
            );
          },
        ),
      ),
    );
  }
}
