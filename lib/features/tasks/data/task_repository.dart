import '../domain/task.dart';

/// Where tasks and subjects live. The controller only knows this interface,
/// so memory (tests) and SQLite (the real app) are interchangeable.
abstract class TaskRepository {
  Future<List<Subject>> subjects();
  Future<List<Task>> tasks();
  Future<void> save(Task task);
  Future<void> delete(String id);
  Future<void> saveSubject(Subject subject);

  /// Deletes the subject and every task that belongs to it.
  Future<void> deleteSubject(String id);
}

class InMemoryTaskRepository implements TaskRepository {
  InMemoryTaskRepository({
    List<Subject> subjects = const [],
    List<Task> tasks = const [],
  })  : _subjects = List.of(subjects),
        _tasks = List.of(tasks);

  /// Sample data for tests and previews. Dates are relative to [now].
  factory InMemoryTaskRepository.sample(DateTime now) {
    DateTime at(int days, int hour, [int minute = 0]) =>
        DateTime(now.year, now.month, now.day + days, hour, minute);
    return InMemoryTaskRepository(
      subjects: const [
        Subject(id: 's1', name: 'Computer Vision', colorIndex: 0),
        Subject(id: 's2', name: 'Statistics', colorIndex: 1),
        Subject(id: 's3', name: 'Islamic Ethics', colorIndex: 3),
      ],
      tasks: [
        Task(
          id: 't1',
          title: 'Lab report: image filtering',
          subjectId: 's1',
          dueAt: at(-1, 23, 59),
          priority: TaskPriority.high,
        ),
        Task(
          id: 't2',
          title: 'Problem set 4',
          subjectId: 's2',
          dueAt: at(0, 17),
          priority: TaskPriority.medium,
        ),
        Task(
          id: 't3',
          title: 'Read chapter 3',
          subjectId: 's3',
          dueAt: at(0, 20),
          priority: TaskPriority.low,
        ),
        Task(
          id: 't4',
          title: 'Project proposal draft',
          subjectId: 's1',
          dueAt: at(2, 23, 59),
          priority: TaskPriority.high,
        ),
        Task(
          id: 't5',
          title: 'Quiz preparation',
          subjectId: 's2',
          dueAt: at(5, 9),
          priority: TaskPriority.medium,
        ),
        Task(
          id: 't6',
          title: 'Weekly reflection',
          subjectId: 's3',
          dueAt: at(-2, 12),
          priority: TaskPriority.low,
          done: true,
        ),
      ],
    );
  }

  final List<Subject> _subjects;
  final List<Task> _tasks;

  @override
  Future<List<Subject>> subjects() async => List.unmodifiable(_subjects);

  @override
  Future<List<Task>> tasks() async => List.unmodifiable(_tasks);

  @override
  Future<void> save(Task task) async {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index == -1) {
      _tasks.add(task);
    } else {
      _tasks[index] = task;
    }
  }

  @override
  Future<void> delete(String id) async {
    _tasks.removeWhere((t) => t.id == id);
  }

  @override
  Future<void> saveSubject(Subject subject) async {
    final index = _subjects.indexWhere((s) => s.id == subject.id);
    if (index == -1) {
      _subjects.add(subject);
    } else {
      _subjects[index] = subject;
    }
  }

  @override
  Future<void> deleteSubject(String id) async {
    _subjects.removeWhere((s) => s.id == id);
    _tasks.removeWhere((t) => t.subjectId == id);
  }
}
