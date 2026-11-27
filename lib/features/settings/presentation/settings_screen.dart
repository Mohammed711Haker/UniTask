import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_palette.dart';
import '../application/settings_controller.dart';

/// Language and appearance. Both options apply instantly.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.settings;
    final l10n = context.l10n;
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 32),
        children: [
          Text(
            l10n.tr('settings_title'),
            style: textTheme.headlineMedium?.copyWith(
              color: palette.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 24),
          _SectionTitle(
            title: l10n.tr('settings_language'),
            hint: l10n.tr('settings_language_hint'),
          ),
          const SizedBox(height: 12),
          LanguageSelector(settings: settings),
          const SizedBox(height: 28),
          _SectionTitle(
            title: l10n.tr('settings_appearance'),
            hint: l10n.tr('settings_appearance_hint'),
          ),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                icon: const Icon(Icons.brightness_auto_rounded, size: 18),
                label: Text(l10n.tr('theme_system')),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: const Icon(Icons.light_mode_rounded, size: 18),
                label: Text(l10n.tr('theme_light')),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: const Icon(Icons.dark_mode_rounded, size: 18),
                label: Text(l10n.tr('theme_dark')),
              ),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (selection) =>
                settings.setThemeMode(selection.first),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleMedium?.copyWith(
            color: palette.text,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          hint,
          style: textTheme.bodySmall?.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}

/// One row per language. Names are written in their own language so a user
/// can always find theirs, even after switching by mistake.
class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key, required this.settings, this.onChanged});

  final SettingsController settings;

  /// Called after a language was picked (the quick sheet closes itself).
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final current = settings.settings.languageCode;
    final options = <(String?, String)>[
      (null, l10n.tr('language_system')),
      ('en', l10n.tr('language_en')),
      ('id', l10n.tr('language_id')),
      ('ar', l10n.tr('language_ar')),
    ];

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            _LanguageRow(
              label: options[i].$2,
              selected: current == options[i].$1,
              onTap: () {
                settings.setLanguage(options[i].$1);
                onChanged?.call();
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: palette.text,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                      ),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: selected
                    ? Icon(
                        Icons.check_circle_rounded,
                        key: const ValueKey('selected'),
                        color: palette.primary,
                      )
                    : Icon(
                        Icons.circle_outlined,
                        key: const ValueKey('unselected'),
                        color: palette.line,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quick language switcher opened from the header of the tasks screen.
Future<void> showLanguageSheet(BuildContext context) {
  final settings = context.settings;
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.palette.background,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sheetContext.l10n.tr('settings_language'),
            style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                  color: sheetContext.palette.text,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 14),
          LanguageSelector(
            settings: settings,
            onChanged: () => Navigator.of(sheetContext).pop(),
          ),
        ],
      ),
    ),
  );
}
