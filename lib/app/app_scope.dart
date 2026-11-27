import 'package:flutter/widgets.dart';

import '../features/settings/application/settings_controller.dart';
import '../features/tasks/application/tasks_controller.dart';

/// Gives every widget access to the settings (language and theme).
class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({
    super.key,
    required SettingsController controller,
    required super.child,
  }) : super(notifier: controller);

  static SettingsController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'SettingsScope not found in the widget tree');
    return scope!.notifier!;
  }
}

/// Gives every widget access to the tasks.
class TasksScope extends InheritedNotifier<TasksController> {
  const TasksScope({
    super.key,
    required TasksController controller,
    required super.child,
  }) : super(notifier: controller);

  static TasksController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<TasksScope>();
    assert(scope != null, 'TasksScope not found in the widget tree');
    return scope!.notifier!;
  }
}

extension AppScopeContext on BuildContext {
  SettingsController get settings => SettingsScope.of(this);
  TasksController get tasks => TasksScope.of(this);
}
