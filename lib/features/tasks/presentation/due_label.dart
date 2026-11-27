import '../../../core/l10n/app_localizations.dart';

/// "Today · 17:00", "Tomorrow · 09:00" or "Sat, Nov 7 · 23:59".
String dueLabel(AppLocalizations l10n, DateTime due, DateTime now) {
  final days = DateTime.utc(due.year, due.month, due.day)
      .difference(DateTime.utc(now.year, now.month, now.day))
      .inDays;
  final time = l10n.formatTime(due);
  if (days == 0) return '${l10n.tr('rel_today')} · $time';
  if (days == 1) return '${l10n.tr('rel_tomorrow')} · $time';
  return '${l10n.formatDate(due)} · $time';
}
