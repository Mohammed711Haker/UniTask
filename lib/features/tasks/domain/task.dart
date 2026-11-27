import 'package:flutter/foundation.dart';

enum TaskPriority { low, medium, high }

@immutable
class Subject {
  const Subject({required this.id, required this.name, required this.colorIndex});

  final String id;
  final String name;

  /// Index into `AppPalette.subjectColors`.
  final int colorIndex;
}

@immutable
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.subjectId,
    required this.dueAt,
    this.priority = TaskPriority.medium,
    this.done = false,
    this.archived = false,
  });

  final String id;
  final String title;
  final String subjectId;
  final DateTime dueAt;
  final TaskPriority priority;
  final bool done;

  /// A finished task that was moved out of the main list into the archive.
  /// Only finished tasks can be archived.
  final bool archived;

  Task copyWith({
    String? title,
    String? subjectId,
    DateTime? dueAt,
    TaskPriority? priority,
    bool? done,
    bool? archived,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      subjectId: subjectId ?? this.subjectId,
      dueAt: dueAt ?? this.dueAt,
      priority: priority ?? this.priority,
      done: done ?? this.done,
      archived: archived ?? this.archived,
    );
  }
}
