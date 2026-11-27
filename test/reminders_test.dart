import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:unitask/features/reminders/application/reminder_coordinator.dart';
import 'package:unitask/features/reminders/data/reminder_service.dart';
import 'package:unitask/features/reminders/domain/reminder_planner.dart';
import 'package:unitask/features/settings/application/settings_controller.dart';
import 'package:unitask/features/settings/data/settings_repository.dart';
import 'package:unitask/features/settings/domain/app_settings.dart';
import 'package:unitask/features/tasks/application/tasks_controller.dart';
import 'package:unitask/features/tasks/data/task_repository.dart';

/// Remembers what would be scheduled, without touching Android.
class _FakeService implements ReminderService {
  final Map<String, (DateTime, String, String)> scheduled = {};
  int cancelAllCalls = 0;
  int permissionRequests = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> schedule({
    required String id,
    required String title,
    required String body,
    required DateTime fireAt,
  }) async =>
      scheduled[id] = (fireAt, title, body);

  @override
  Future<void> cancel(String id) async => scheduled.remove(id);

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    scheduled.clear();
  }
}

void main() {
  setUpAll(() async => initializeDateFormatting());

  group('ReminderPlanner', () {
    final now = DateTime(2026, 11, 7, 10, 0);

    test('uses the chosen lead time when there is room', () {
      final due = DateTime(2026, 11, 9, 12, 0);
      expect(
        ReminderPlanner.plan(dueAt: due, now: now, preferredLeadMinutes: 60),
        DateTime(2026, 11, 9, 11, 0),
      );
      expect(
        ReminderPlanner.plan(dueAt: due, now: now, preferredLeadMinutes: 1440),
        DateTime(2026, 11, 8, 12, 0),
      );
    });

    test('falls back to a shorter lead time when the chosen one does not fit', () {
      final due = DateTime(2026, 11, 7, 12, 0); // two hours away
      expect(
        ReminderPlanner.plan(dueAt: due, now: now, preferredLeadMinutes: 1440),
        DateTime(2026, 11, 7, 11, 0), // 1 hour before: 3 hours does not fit
      );
    });

    test('returns null when the deadline is closer than 15 minutes or past', () {
      expect(
        ReminderPlanner.plan(
          dueAt: DateTime(2026, 11, 7, 10, 10),
          now: now,
          preferredLeadMinutes: 60,
        ),
        isNull,
      );
      expect(
        ReminderPlanner.plan(
          dueAt: DateTime(2026, 11, 6, 10, 0),
          now: now,
          preferredLeadMinutes: 60,
        ),
        isNull,
      );
    });
  });

  group('ReminderCoordinator', () {
    final now = DateTime(2026, 11, 7, 10, 0);

    Future<
        ({
          _FakeService service,
          TasksController tasks,
          SettingsController settings,
          ReminderCoordinator coordinator,
        })> start({AppSettings? initial}) async {
      final service = _FakeService();
      final tasks = TasksController(
        InMemoryTaskRepository.sample(now),
        clock: () => now,
      );
      final settings = SettingsController(
        MemorySettingsRepository(initial ?? const AppSettings(languageCode: 'en')),
      );
      await settings.load();
      await tasks.load();
      final coordinator = ReminderCoordinator(
        service: service,
        tasks: tasks,
        settings: settings,
        clock: () => now,
      );
      await coordinator.start();
      await coordinator.idle();
      return (
        service: service,
        tasks: tasks,
        settings: settings,
        coordinator: coordinator,
      );
    }

    test('starts clean and schedules only open tasks that still have time', () async {
      final app = await start();
      // Sample data: t1 overdue (no room), t2 17:00 today, t3 20:00 today,
      // t4 and t5 in the coming days, t6 already done.
      expect(app.service.cancelAllCalls, 1);
      expect(app.service.scheduled.keys.toSet(), {'t2', 't3', 't4', 't5'});
      expect(app.service.permissionRequests, 1);
    });

    test('ticking a task cancels its reminder, un-ticking brings it back', () async {
      final app = await start();
      final t2 = app.tasks.allTasks.firstWhere((t) => t.id == 't2');

      await app.tasks.toggle(t2);
      await app.coordinator.idle();
      expect(app.service.scheduled.containsKey('t2'), isFalse);

      await app.tasks.toggle(app.tasks.allTasks.firstWhere((t) => t.id == 't2'));
      await app.coordinator.idle();
      expect(app.service.scheduled.containsKey('t2'), isTrue);
    });

    test('deleting a task cancels its reminder', () async {
      final app = await start();
      await app.tasks.delete(app.tasks.allTasks.firstWhere((t) => t.id == 't3'));
      await app.coordinator.idle();
      expect(app.service.scheduled.containsKey('t3'), isFalse);
    });

    test('a new task gets a reminder at the chosen lead time', () async {
      final app = await start();
      final task = await app.tasks.add(
        title: 'Essay',
        subjectId: 's1',
        dueAt: DateTime(2026, 11, 10, 12, 0),
      );
      await app.coordinator.idle();
      expect(app.service.scheduled[task.id]!.$1, DateTime(2026, 11, 10, 11, 0));
    });

    test('changing the lead time reschedules', () async {
      final app = await start();
      await app.settings.setReminderLead(15);
      await app.coordinator.idle();
      final t4 = app.tasks.allTasks.firstWhere((t) => t.id == 't4');
      expect(
        app.service.scheduled['t4']!.$1,
        t4.dueAt.subtract(const Duration(minutes: 15)),
      );
    });

    test('switching reminders off cancels everything, on schedules again', () async {
      final app = await start();
      await app.settings.setRemindersEnabled(false);
      await app.coordinator.idle();
      expect(app.service.scheduled, isEmpty);

      await app.settings.setRemindersEnabled(true);
      await app.coordinator.idle();
      expect(app.service.scheduled.keys.toSet(), {'t2', 't3', 't4', 't5'});
    });

    test('the text follows the app language and names the subject', () async {
      final app = await start();
      expect(app.service.scheduled['t2']!.$2, contains('Statistics'));
      expect(app.service.scheduled['t2']!.$3, contains('Problem set 4'));

      await app.settings.setLanguage('ar');
      await app.coordinator.idle();
      expect(app.service.scheduled['t2']!.$2, contains('تذكير'));
    });

    test('does not ask for permission when reminders start switched off', () async {
      final app = await start(
        initial: const AppSettings(languageCode: 'en', remindersEnabled: false),
      );
      expect(app.service.permissionRequests, 0);
      expect(app.service.scheduled, isEmpty);
    });
  });
}
