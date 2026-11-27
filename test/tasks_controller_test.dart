import 'package:flutter_test/flutter_test.dart';
import 'package:unitask/features/tasks/application/tasks_controller.dart';
import 'package:unitask/features/tasks/data/task_repository.dart';
import 'package:unitask/features/tasks/domain/task.dart';

void main() {
  final now = DateTime(2026, 11, 7, 10, 30); // a fixed "today"

  TasksController make() {
    final repository = InMemoryTaskRepository.sample(now);
    return TasksController(repository, clock: () => now);
  }

  test('groups tasks into overdue, today, upcoming and done', () async {
    final controller = make();
    await controller.load();
    final sections = controller.sections;

    expect(sections[TaskSection.overdue]!.map((t) => t.id), ['t1']);
    expect(sections[TaskSection.today]!.map((t) => t.id), ['t2', 't3']);
    expect(sections[TaskSection.upcoming]!.map((t) => t.id), ['t4', 't5']);
    expect(sections[TaskSection.done]!.map((t) => t.id), ['t6']);
  });

  test('filters narrow the list', () async {
    final controller = make();
    await controller.load();

    controller.setFilter(TaskFilter.today);
    expect(controller.sections.keys, [TaskSection.overdue, TaskSection.today]);

    controller.setFilter(TaskFilter.upcoming);
    expect(controller.sections.keys, [TaskSection.upcoming]);

    controller.setFilter(TaskFilter.done);
    expect(controller.sections.keys, [TaskSection.done]);
  });

  test('remaining count ignores finished tasks', () async {
    final controller = make();
    await controller.load();
    expect(controller.remainingCount, 5);
  });

  test('add, toggle, delete and restore update the list', () async {
    final controller = make();
    await controller.load();

    final added = await controller.add(
      title: '  New task  ',
      subjectId: 's1',
      dueAt: DateTime(2026, 11, 7, 23, 59),
    );
    expect(added.title, 'New task');
    expect(controller.sectionOf(added), TaskSection.today);
    expect(controller.remainingCount, 6);

    await controller.toggle(added);
    expect(controller.remainingCount, 5);
    expect(
      controller.allTasks.firstWhere((t) => t.id == added.id).done,
      isTrue,
    );

    await controller.delete(added);
    expect(controller.allTasks.any((t) => t.id == added.id), isFalse);

    await controller.restore(added.copyWith(done: true));
    expect(controller.allTasks.any((t) => t.id == added.id), isTrue);
  });

  test('restore does not duplicate a task that is still there', () async {
    final controller = make();
    await controller.load();
    final first = controller.allTasks.first;
    await controller.restore(first);
    expect(controller.allTasks.where((t) => t.id == first.id), hasLength(1));
  });

  test('every task is linked to a subject', () async {
    final controller = make();
    await controller.load();
    for (final task in controller.allTasks) {
      expect(controller.subjectOf(task), isNotNull);
    }
  });

  test('priority and defaults', () async {
    final controller = make();
    await controller.load();
    final task = await controller.add(
      title: 'x',
      subjectId: 's2',
      dueAt: now,
    );
    expect(task.priority, TaskPriority.medium);
    expect(task.done, isFalse);
  });

  test('progress and due-today counters', () async {
    final controller = make();
    await controller.load();
    expect(controller.totalCount, 6);
    expect(controller.doneCount, 1);
    expect(controller.progress, closeTo(1 / 6, 0.0001));
    // one overdue + two due today
    expect(controller.dueTodayCount, 3);
  });

  test('update replaces a task and ignores unknown ids', () async {
    final controller = make();
    await controller.load();
    final first = controller.allTasks.firstWhere((t) => t.id == 't2');
    await controller.update(first.copyWith(title: 'Renamed', priority: TaskPriority.high));
    final saved = controller.allTasks.firstWhere((t) => t.id == 't2');
    expect(saved.title, 'Renamed');
    expect(saved.priority, TaskPriority.high);

    final ghost = Task(
      id: 'nope',
      title: 'x',
      subjectId: 's1',
      dueAt: now,
    );
    await controller.update(ghost);
    expect(controller.allTasks.any((t) => t.id == 'nope'), isFalse);
  });

  test('adding a subject, then deleting it removes its tasks too', () async {
    final controller = make();
    await controller.load();

    final subject = await controller.addSubject(name: '  Networks ', colorIndex: 2);
    expect(subject.name, 'Networks');
    expect(controller.subjects, hasLength(4));

    await controller.add(title: 'Subnetting', subjectId: subject.id, dueAt: now);
    expect(controller.taskCountOf(subject), 1);

    await controller.deleteSubject(subject);
    expect(controller.subjects, hasLength(3));
    expect(controller.allTasks.any((t) => t.subjectId == subject.id), isFalse);
    expect(controller.allTasks, hasLength(6));
  });
}
