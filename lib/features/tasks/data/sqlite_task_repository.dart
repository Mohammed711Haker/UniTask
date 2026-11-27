import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../domain/task.dart';
import 'task_repository.dart';

/// Stores subjects and tasks in a SQLite file on the phone.
///
/// Tables:
///   subjects(id, name, color_index)
///   tasks(id, title, subject_id -> subjects.id, due_at, priority, done,
///         archived)
/// Deleting a subject removes its tasks (ON DELETE CASCADE).
class SqliteTaskRepository implements TaskRepository {
  SqliteTaskRepository._(this._db);

  final Database _db;

  static Future<SqliteTaskRepository> open() async {
    final folder = await getDatabasesPath();
    final db = await openDatabase(
      p.join(folder, 'unitask_v2.db'),
      version: 2,
      onConfigure: (db) async {
        // SQLite ignores foreign keys unless this is switched on.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE subjects (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            color_index INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE tasks (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            subject_id TEXT NOT NULL
              REFERENCES subjects(id) ON DELETE CASCADE,
            due_at INTEGER NOT NULL,
            priority INTEGER NOT NULL,
            done INTEGER NOT NULL,
            archived INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('CREATE INDEX idx_tasks_subject ON tasks(subject_id)');
      },
      // Version 2 added the archive. Existing tasks simply start unarchived.
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE tasks ADD COLUMN archived INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
    );
    return SqliteTaskRepository._(db);
  }

  @override
  Future<List<Subject>> subjects() async {
    final rows = await _db.query('subjects', orderBy: 'rowid');
    return [
      for (final row in rows)
        Subject(
          id: row['id'] as String,
          name: row['name'] as String,
          colorIndex: row['color_index'] as int,
        ),
    ];
  }

  @override
  Future<List<Task>> tasks() async {
    final rows = await _db.query('tasks', orderBy: 'rowid');
    return [
      for (final row in rows)
        Task(
          id: row['id'] as String,
          title: row['title'] as String,
          subjectId: row['subject_id'] as String,
          dueAt: DateTime.fromMillisecondsSinceEpoch(row['due_at'] as int),
          priority: TaskPriority.values[
              (row['priority'] as int).clamp(0, TaskPriority.values.length - 1)],
          done: (row['done'] as int) == 1,
          archived: (row['archived'] as int) == 1,
        ),
    ];
  }

  // "Insert or replace" is avoided on purpose: replacing a subject row would
  // delete it first and, through the cascade, delete all of its tasks.
  Future<void> _upsert(String table, Map<String, Object?> values) async {
    final updated = await _db.update(
      table,
      values,
      where: 'id = ?',
      whereArgs: [values['id']],
    );
    if (updated == 0) await _db.insert(table, values);
  }

  @override
  Future<void> save(Task task) => _upsert('tasks', {
        'id': task.id,
        'title': task.title,
        'subject_id': task.subjectId,
        'due_at': task.dueAt.millisecondsSinceEpoch,
        'priority': task.priority.index,
        'done': task.done ? 1 : 0,
        'archived': task.archived ? 1 : 0,
      });

  @override
  Future<void> delete(String id) =>
      _db.delete('tasks', where: 'id = ?', whereArgs: [id]);

  @override
  Future<void> saveSubject(Subject subject) => _upsert('subjects', {
        'id': subject.id,
        'name': subject.name,
        'color_index': subject.colorIndex,
      });

  @override
  Future<void> deleteSubject(String id) =>
      _db.delete('subjects', where: 'id = ?', whereArgs: [id]);
}
