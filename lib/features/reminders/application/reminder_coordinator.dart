import 'package:flutter/foundation.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/bidi.dart';
import '../../settings/application/settings_controller.dart';
import '../../tasks/application/tasks_controller.dart';
import '../data/reminder_service.dart';
import '../domain/reminder_planner.dart';

/// Keeps the scheduled notifications in step with the tasks.
///
/// Instead of asking every action (add, edit, tick, archive, delete, rename a
/// subject, change language...) to remember the notifications, the coordinator
/// listens to the tasks and the settings and, after any change, works out
/// which reminders should exist and only touches the ones that differ.
class ReminderCoordinator {
  ReminderCoordinator({
    required ReminderService service,
    required TasksController tasks,
    required SettingsController settings,
    DateTime Function()? clock,
  })  : _service = service,
        _tasks = tasks,
        _settings = settings,
        _clock = clock ?? DateTime.now;

  final ReminderService _service;
  final TasksController _tasks;
  final SettingsController _settings;
  final DateTime Function() _clock;

  /// What is currently scheduled: task id -> (when, title, body).
  final Map<String, (DateTime, String, String)> _scheduled = {};
  bool _cleared = false;

  // Plugin calls are asynchronous; running them one after another keeps two
  // quick changes from overtaking each other.
  Future<void> _queue = Future<void>.value();

  /// Starts the service, asks for permission when reminders are on, and then
  /// follows every change. Call it after `runApp`, so a slow plugin can never
  /// delay the first screen.
  Future<void> start() async {
    try {
      await _service.initialize();
      if (_settings.remindersEnabled) await _service.requestPermission();
    } catch (error) {
      debugPrint('Reminders could not start: $error');
    }
    _tasks.addListener(sync);
    _settings.addListener(sync);
    sync();
  }

  void dispose() {
    _tasks.removeListener(sync);
    _settings.removeListener(sync);
  }

  Future<bool> requestPermission() => _service.requestPermission();

  /// Re-plans the reminders. Called automatically after every change; public
  /// so tests can wait for it with [idle].
  void sync() {
    _queue = _queue.then((_) => _apply()).catchError((Object error) {
      debugPrint('Could not update reminders: $error');
    });
  }

  /// Completes when every queued update has finished.
  Future<void> idle() => _queue;

  Future<void> _apply() async {
    // Wait until the saved tasks are loaded, otherwise an empty list would
    // look like "everything was deleted".
    if (_tasks.loading) return;

    // First run in this launch: start from a clean slate, so reminders of
    // tasks removed while the app was closed cannot linger.
    if (!_cleared) {
      await _service.cancelAll();
      _cleared = true;
    }

    final now = _clock();
    final desired = <String, (DateTime, String, String)>{};
    if (_settings.remindersEnabled) {
      final l10n = AppLocalizations(_settings.effectiveLocale);
      for (final task in _tasks.allTasks) {
        if (task.done || task.archived) continue;
        final fireAt = ReminderPlanner.plan(
          dueAt: task.dueAt,
          now: now,
          preferredLeadMinutes: _settings.reminderLeadMinutes,
        );
        if (fireAt == null) continue;
        final subject = _tasks.subjectOf(task);
        final title = subject == null
            ? l10n.tr('notif_title')
            : '${bidiIsolate(subject.name)} · ${l10n.tr('notif_title')}';
        final body = l10n.tr('notif_body', {
          'title': bidiIsolate(task.title),
          'when': '${l10n.formatDate(task.dueAt)} · ${l10n.formatTime(task.dueAt)}',
        });
        desired[task.id] = (fireAt, title, body);
      }
    }

    for (final id in _scheduled.keys.toList()) {
      if (!desired.containsKey(id)) {
        await _service.cancel(id);
        _scheduled.remove(id);
      }
    }
    for (final entry in desired.entries) {
      if (_scheduled[entry.key] == entry.value) continue;
      final (fireAt, title, body) = entry.value;
      await _service.schedule(
        id: entry.key,
        title: title,
        body: body,
        fireAt: fireAt,
      );
      _scheduled[entry.key] = entry.value;
    }
  }
}
