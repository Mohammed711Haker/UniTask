import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:unitask/app/app.dart';
import 'package:unitask/core/theme/app_palette.dart';
import 'package:unitask/features/settings/application/settings_controller.dart';
import 'package:unitask/features/settings/data/settings_repository.dart';
import 'package:unitask/features/tasks/application/tasks_controller.dart';
import 'package:unitask/features/tasks/data/task_repository.dart';
import 'package:unitask/features/tasks/presentation/widgets/add_task_sheet.dart';

class _Harness {
  _Harness(this.settings, this.tasks);

  final SettingsController settings;
  final TasksController tasks;
}

Future<_Harness> _start(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(412, 900);
  addTearDown(tester.view.reset);

  final settings = SettingsController(MemorySettingsRepository());
  final tasks = TasksController(InMemoryTaskRepository.sample(DateTime.now()));
  await settings.load();
  await tasks.load();

  await tester.pumpWidget(UniTaskApp(settings: settings, tasks: tasks));
  await tester.pumpAndSettle();
  return _Harness(settings, tasks);
}

TextDirection _direction(WidgetTester tester) =>
    Directionality.of(tester.element(find.byType(Scaffold).first));

void main() {
  setUpAll(() async => initializeDateFormatting());

  testWidgets('starts in English, left to right, with the add button at the end',
      (tester) async {
    await _start(tester);

    expect(find.text('My tasks'), findsOneWidget);
    expect(_direction(tester), TextDirection.ltr);
    final add = tester.getCenter(find.byKey(const Key('add_button')));
    expect(add.dx, greaterThan(412 / 2));
  });

  testWidgets('switching to Arabic flips the whole layout instantly',
      (tester) async {
    final app = await _start(tester);

    await app.settings.setLanguage('ar');
    await tester.pumpAndSettle();

    expect(find.text('مهامي'), findsOneWidget);
    expect(find.text('My tasks'), findsNothing);
    expect(_direction(tester), TextDirection.rtl);
    // The round add button moves to the start side, the left in RTL.
    final add = tester.getCenter(find.byKey(const Key('add_button')));
    expect(add.dx, lessThan(412 / 2));

    await app.settings.setLanguage('id');
    await tester.pumpAndSettle();
    expect(find.text('Tugas saya'), findsOneWidget);
    expect(_direction(tester), TextDirection.ltr);

    await app.settings.setLanguage(null);
    await tester.pumpAndSettle();
    expect(find.text('My tasks'), findsOneWidget);
  });

  testWidgets('dark mode uses the dark palette', (tester) async {
    final app = await _start(tester);
    final context = tester.element(find.byType(Scaffold).first);
    expect(context.palette.background, AppPalette.light.background);

    await app.settings.setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle();

    final darkContext = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(darkContext).brightness, Brightness.dark);
    expect(darkContext.palette.background, AppPalette.dark.background);
  });

  testWidgets('completing a task updates the count and offers undo',
      (tester) async {
    final app = await _start(tester);
    expect(app.tasks.remainingCount, 5);

    await tester.tap(find.byKey(const ValueKey('check_t1')));
    await tester.pumpAndSettle();

    expect(app.tasks.remainingCount, 4);
    expect(find.text('Task completed'), findsOneWidget);
  });

  testWidgets('adding a task from the sheet saves it', (tester) async {
    final app = await _start(tester);

    await tester.tap(find.byKey(const Key('add_button')));
    await tester.pumpAndSettle();
    expect(find.byType(AddTaskSheet), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Buy lab notebook');
    await tester.ensureVisible(find.byKey(const Key('task_save')));
    await tester.tap(find.byKey(const Key('task_save')));
    await tester.pumpAndSettle();

    expect(find.byType(AddTaskSheet), findsNothing);
    expect(app.tasks.allTasks.any((t) => t.title == 'Buy lab notebook'), isTrue);
    expect(app.tasks.remainingCount, 6);
  });

  testWidgets('an empty title is rejected', (tester) async {
    final app = await _start(tester);

    await tester.tap(find.byKey(const Key('add_button')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('task_save')));
    await tester.tap(find.byKey(const Key('task_save')));
    await tester.pumpAndSettle();

    expect(find.text('Please enter a task title.'), findsOneWidget);
    expect(app.tasks.remainingCount, 5);
  });

  testWidgets('the settings tab shows the language options', (tester) async {
    await _start(tester);

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();

    expect(find.text('English'), findsOneWidget);
    expect(find.text('Bahasa Indonesia'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
  });

  testWidgets('the progress card shows how many tasks are done', (tester) async {
    await _start(tester);
    expect(find.text('1 of 6 done'), findsOneWidget);
    expect(find.text('17%'), findsOneWidget);
  });

  testWidgets('tapping a task opens the editor and saves the change',
      (tester) async {
    final app = await _start(tester);

    await tester.tap(find.textContaining('Problem set 4'));
    await tester.pumpAndSettle();
    expect(find.text('Edit task'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Problem set 5');
    await tester.ensureVisible(find.byKey(const Key('task_save')));
    await tester.tap(find.byKey(const Key('task_save')));
    await tester.pumpAndSettle();

    expect(find.byType(AddTaskSheet), findsNothing);
    expect(app.tasks.allTasks.firstWhere((t) => t.id == 't2').title, 'Problem set 5');
    expect(app.tasks.allTasks, hasLength(6));
  });

  testWidgets('the header button switches the language from anywhere',
      (tester) async {
    await _start(tester);

    await tester.tap(find.byKey(const Key('language_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(find.text('مهامي'), findsOneWidget);
    expect(_direction(tester), TextDirection.rtl);
  });

  testWidgets('subjects: add one, then delete one together with its tasks',
      (tester) async {
    final app = await _start(tester);

    await tester.tap(find.text('Subjects').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Computer Vision'), findsOneWidget);
    expect(find.text('2 tasks'), findsWidgets);

    await tester.tap(find.byKey(const Key('add_button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('subject_name_field')), 'Networks');
    await tester.tap(find.byKey(const Key('subject_save')));
    await tester.pumpAndSettle();
    expect(app.tasks.subjects, hasLength(4));
    expect(find.textContaining('Networks'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_delete_subject')));
    await tester.pumpAndSettle();

    expect(app.tasks.subjects, hasLength(3));
    expect(app.tasks.allTasks, hasLength(4)); // the 2 tasks of s1 are gone
  });

  testWidgets('archive: a finished task moves to the Archive filter',
      (tester) async {
    final app = await _start(tester);
    expect(find.text('Weekly reflection'), findsOneWidget);

    await app.tasks.archiveCompleted();
    await tester.pumpAndSettle();
    expect(find.text('Weekly reflection'), findsNothing);

    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly reflection'), findsOneWidget);
    expect(find.text('Archived'), findsOneWidget);
  });

  testWidgets('settings: reminders can be switched off and the lead time chosen',
      (tester) async {
    final app = await _start(tester);
    // A tall screen, so the whole settings list is visible without scrolling.
    tester.view.physicalSize = const Size(412, 1700);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    expect(find.text('1 hour before'), findsOneWidget);

    await tester.tap(find.text('1 day before'));
    await tester.pumpAndSettle();
    expect(app.settings.reminderLeadMinutes, 1440);

    await tester.tap(find.byKey(const Key('reminders_switch')));
    await tester.pumpAndSettle();
    expect(app.settings.remindersEnabled, isFalse);
    expect(find.text('1 hour before'), findsNothing);
  });
}
