import 'package:flutter/foundation.dart';

import '../data/task_repository.dart';
import '../domain/task.dart';

enum TaskFilter { all, today, upcoming, done, archived }

/// Which group a task belongs to on the list.
enum TaskSection { overdue, today, upcoming, done, archived }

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
    if (task.archived) return TaskSection.archived;
    if (task.done) return TaskSection.done;
    if (task.dueAt.isBefore(_startOfToday)) return TaskSection.overdue;
    if (task.dueAt.isBefore(_startOfTomorrow)) return TaskSection.today;
    return TaskSection.upcoming;
  }

  /// Every task that is not in the archive. The summary numbers below only
  /// count these, so archiving a finished task cleans up the progress card.
  List<Task> get _active => _tasks.where((t) => !t.archived).toList();

  /// Tasks still to do (not done).
  int get remainingCount => _active.where((t) => !t.done).length;

  int get totalCount => _active.length;
  int get doneCount => _active.where((t) => t.done).length;

  int get archivedCount => _tasks.where((t) => t.archived).length;

  /// Share of finished tasks, from 0 to 1 (0 when there are no tasks).
  double get progress => totalCount == 0 ? 0 : doneCount / totalCount;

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
        TaskFilter.all => [
            TaskSection.overdue,
            TaskSection.today,
            TaskSection.upcoming,
            TaskSection.done,
          ],
        TaskFilter.today => [TaskSection.overdue, TaskSection.today],
        TaskFilter.upcoming => [TaskSection.upcoming],
        TaskFilter.done => [TaskSection.done],
        TaskFilter.archived => [TaskSection.archived],
      },
    };
    final result = <TaskSection, List<Task>>{};
    for (final section in TaskSection.values) {
      if (!visible.contains(section)) continue;
      final items = _tasks.where((t) => sectionOf(t) == section).toList()
        ..sort((a, b) {
          // Done: most recent first. Others: soonest deadline first.
          return (section == TaskSection.done || section == TaskSection.archived)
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

  /// Marks a task done or not done. Either way it leaves the archive: an
  /// archived task that is ticked again goes back to the main list.
  Future<void> toggle(Task task) async {
    final updated = task.copyWith(done: !task.done, archived: false);
    _tasks = [for (final t in _tasks) t.id == task.id ? updated : t];
    notifyListeners();
    await _repository.save(updated);
  }

  /// Moves a finished task into the archive. Open tasks cannot be archived.
  Future<void> archive(Task task) async {
    if (!task.done) return;
    await update(task.copyWith(archived: true));
  }

  /// Brings an archived task back to the Done list.
  Future<void> unarchive(Task task) => update(task.copyWith(archived: false));

  /// Archives every finished task and returns them (so the caller can offer
  /// an "Undo"). Returns an empty list when there was nothing to archive.
  Future<List<Task>> archiveCompleted() async {
    final finished = _tasks.where((t) => t.done && !t.archived).toList();
    if (finished.isEmpty) return const [];
    final ids = {for (final t in finished) t.id};
    _tasks = [
      for (final t in _tasks) ids.contains(t.id) ? t.copyWith(archived: true) : t,
    ];
    notifyListeners();
    for (final t in finished) {
      await _repository.save(t.copyWith(archived: true));
    }
    return finished;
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
