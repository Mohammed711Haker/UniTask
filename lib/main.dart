import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'features/settings/application/settings_controller.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/tasks/application/tasks_controller.dart';
import 'features/tasks/data/sqlite_task_repository.dart';
import 'features/tasks/data/task_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Date names for English, Indonesian and Arabic.
  await initializeDateFormatting();

  final settings = SettingsController(SharedPrefsSettingsRepository());
  final tasks = TasksController(await _openTaskRepository());

  try {
    await settings.load();
  } catch (error) {
    // A broken preference file must never stop the app from opening.
    debugPrint('Could not load settings: $error');
  }
  try {
    await tasks.load();
  } catch (error) {
    debugPrint('Could not load tasks: $error');
  }

  runApp(UniTaskApp(settings: settings, tasks: tasks));
}

/// Opens the SQLite database. If it cannot be opened the app still starts
/// with an empty in-memory list instead of crashing on the splash screen.
Future<TaskRepository> _openTaskRepository() async {
  try {
    return await SqliteTaskRepository.open();
  } catch (error) {
    debugPrint('Could not open the database: $error');
    return InMemoryTaskRepository();
  }
}
