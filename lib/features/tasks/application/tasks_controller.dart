import 'package:flutter/foundation.dart';

import '../data/task_repository.dart';
import '../domain/task.dart';

enum TaskFilter { all, today, upcoming, done }

/// Which group a task belongs to on the list.
enum TaskSection { overdue, today, upcoming, done }

class TasksController extends ChangeNotifier {
  TasksController(this._repository, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final TaskRepository _repository;
  final DateTime Function() _clock;

  List<Task> _tasks = const [];
  List<Subject> _subjects = const [];
  TaskFilter _filter = TaskFilter.all;
  bool _loading = true;
  int _nextId = 1;

  bool get loading => _loading;
  TaskFilter get filter => _filter;
  List<Subject> get subjects => _subjects;
  List<Task> get allTasks => _tasks;

  Future<void> load() async {
    _subjects = await _repository.subjects();
    _tasks = await _repository.tasks();
    _loading = false;
    notifyListeners();
  }

  void setFilter(TaskFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  Subject? subjectOf(Task task) {
    for (final subject in _subjects) {
      if (subject.id == task.subjectId) return subject;
    }
    return null;
  }

  // ---- Derived data -------------------------------------------------------

  DateTime get _startOfToday {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime get _startOfTomorrow {
    final today = _startOfToday;
    return DateTime(today.year, today.month, today.day + 1);
  }

  TaskSection sectionOf(Task task) {
    if (task.done) return TaskSection.done;
    if (task.dueAt.isBefore(_startOfToday)) return TaskSection.overdue;
    if (task.dueAt.isBefore(_startOfTomorrow)) return TaskSection.today;
    return TaskSection.upcoming;
  }

  /// Tasks still to do (not done).
  int get remainingCount => _tasks.where((t) => !t.done).length;

  int get totalCount => _tasks.length;
  int get doneCount => _tasks.where((t) => t.done).length;

  /// Share of finished tasks, from 0 to 1 (0 when there are no tasks).
  double get progress => _tasks.isEmpty ? 0 : doneCount / _tasks.length;

  /// Open tasks that are due today or already late.
  int get dueTodayCount => _tasks.where((t) {
        final section = sectionOf(t);
        return section == TaskSection.today || section == TaskSection.overdue;
      }).length;

  int taskCountOf(Subject subject) =>
      _tasks.where((t) => t.subjectId == subject.id).length;

  /// Tasks grouped for the list, already filtered and ordered. Empty groups
  /// are left out.
  Map<TaskSection, List<Task>> get sections {
    final visible = <TaskSection>{
      ...switch (_filter) {
        TaskFilter.all => TaskSection.values,
        TaskFilter.today => [TaskSection.overdue, TaskSection.today],
        TaskFilter.upcoming => [TaskSection.upcoming],
        TaskFilter.done => [TaskSection.done],
      },
    };
    final result = <TaskSection, List<Task>>{};
    for (final section in TaskSection.values) {
      if (!visible.contains(section)) continue;
      final items = _tasks.where((t) => sectionOf(t) == section).toList()
        ..sort((a, b) {
          // Done: most recent first. Others: soonest deadline first.
          return section == TaskSection.done
              ? b.dueAt.compareTo(a.dueAt)
              : a.dueAt.compareTo(b.dueAt);
        });
      if (items.isNotEmpty) result[section] = items;
    }
    return result;
  }

  // ---- Actions ------------------------------------------------------------
  //
  // Every action updates the list first and saves afterwards. The screen
  // reacts instantly (a swiped-away task must leave the tree in the same
  // frame), and a slow database can never make the UI wait.

  Future<Task> add({
    required String title,
    required String subjectId,
    required DateTime dueAt,
    TaskPriority priority = TaskPriority.medium,
  }) async {
    final task = Task(
      id: 'task_${_clock().microsecondsSinceEpoch}_${_nextId++}',
      title: title.trim(),
      subjectId: subjectId,
      dueAt: dueAt,
      priority: priority,
    );
    _tasks = [..._tasks, task];
    notifyListeners();
    await _repository.save(task);
    return task;
  }

  /// Replaces a task with an edited copy (same id).
  Future<void> update(Task task) async {
    if (!_tasks.any((t) => t.id == task.id)) return;
    _tasks = [for (final t in _tasks) t.id == task.id ? task : t];
    notifyListeners();
    await _repository.save(task);
  }

  Future<void> toggle(Task task) async {
    final updated = task.copyWith(done: !task.done);
    _tasks = [for (final t in _tasks) t.id == task.id ? updated : t];
    notifyListeners();
    await _repository.save(updated);
  }

  Future<void> delete(Task task) async {
    _tasks = _tasks.where((t) => t.id != task.id).toList();
    notifyListeners();
    await _repository.delete(task.id);
  }

  /// Puts a deleted task back (the "Undo" of a swipe-to-delete).
  Future<void> restore(Task task) async {
    if (_tasks.any((t) => t.id == task.id)) return;
    _tasks = [..._tasks, task];
    notifyListeners();
    await _repository.save(task);
  }

  // ---- Subjects -----------------------------------------------------------

  Future<Subject> addSubject({required String name, required int colorIndex}) async {
    final subject = Subject(
      id: 'subject_${_clock().microsecondsSinceEpoch}_${_nextId++}',
      name: name.trim(),
      colorIndex: colorIndex,
    );
    _subjects = [..._subjects, subject];
    notifyListeners();
    await _repository.saveSubject(subject);
    return subject;
  }

  /// Deletes the subject together with all of its tasks.
  Future<void> deleteSubject(Subject subject) async {
    _subjects = _subjects.where((s) => s.id != subject.id).toList();
    _tasks = _tasks.where((t) => t.subjectId != subject.id).toList();
    notifyListeners();
    await _repository.deleteSubject(subject.id);
  }
}
