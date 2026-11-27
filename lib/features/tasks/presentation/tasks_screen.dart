import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_palette.dart';
import '../application/tasks_controller.dart';
import '../domain/task.dart';
import '../../settings/presentation/settings_screen.dart';
import 'widgets/add_task_sheet.dart';
import 'widgets/empty_state.dart';
import 'widgets/filter_bar.dart';
import 'widgets/progress_card.dart';
import 'widgets/task_tile.dart';

/// The main screen: greeting, a short summary, filters and the grouped list.
/// Swipe a task toward the end of the screen to delete it (with undo); tap the
/// circle to complete it. A finished task can also be swiped toward the start
/// of the screen to archive it, and an archived one the same way to bring it
/// back.
class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  String _sectionTitle(AppLocalizations l10n, TaskSection section) {
    return switch (section) {
      TaskSection.overdue => l10n.tr('section_overdue'),
      TaskSection.today => l10n.tr('section_today'),
      TaskSection.upcoming => l10n.tr('section_upcoming'),
      TaskSection.done => l10n.tr('section_done'),
      TaskSection.archived => l10n.tr('section_archived'),
    };
  }

  void _showUndo(BuildContext context, String message, VoidCallback onUndo) {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(label: l10n.tr('undo'), onPressed: onUndo),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.tasks;
    final l10n = context.l10n;
    final palette = context.palette;
    final sections = tasks.sections;

    final rows = <Widget>[];
    sections.forEach((section, items) {
      rows.add(
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 22, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _sectionTitle(l10n, section),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: section == TaskSection.overdue
                            ? palette.danger
                            : palette.text,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              if (section == TaskSection.done)
                TextButton(
                  key: const Key('archive_completed'),
                  onPressed: () async {
                    final archived = await tasks.archiveCompleted();
                    if (archived.isEmpty || !context.mounted) return;
                    _showUndo(
                      context,
                      l10n.plural('tasks_archived', archived.length),
                      () {
                        for (final t in archived) {
                          tasks.unarchive(t);
                        }
                      },
                    );
                  },
                  child: Text(l10n.tr('archive_completed')),
                ),
              Text(
                l10n.number(items.length),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      );
      for (final task in items) {
        rows.add(
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 4),
            child: _DismissibleTask(
              task: task,
              subject: tasks.subjectOf(task),
              section: section,
              onTap: () => showAddTaskSheet(context, existing: task),
              onToggle: () {
                final wasDone = task.done;
                tasks.toggle(task);
                if (!wasDone) {
                  _showUndo(context, l10n.tr('task_completed'),
                      () => tasks.toggle(task.copyWith(done: true)));
                }
              },
              onDeleted: () {
                tasks.delete(task);
                _showUndo(context, l10n.tr('task_deleted'), () => tasks.restore(task));
              },
              onArchiveToggled: () {
                if (task.archived) {
                  tasks.unarchive(task);
                  _showUndo(context, l10n.tr('task_unarchived'), () => tasks.archive(task));
                } else {
                  tasks.archive(task);
                  _showUndo(context, l10n.tr('task_archived'), () => tasks.unarchive(task));
                }
              },
            ),
          ),
        );
      }
    });

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _Header(
              done: tasks.doneCount,
              total: tasks.totalCount,
              dueToday: tasks.dueTodayCount,
            ),
          ),
          SliverToBoxAdapter(
            child: FilterBar(selected: tasks.filter, onSelected: tasks.setFilter),
          ),
          if (tasks.loading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (rows.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.task_alt_rounded,
                title: l10n.tr('empty_title'),
                message: tasks.filter == TaskFilter.archived
                    ? l10n.tr('archive_empty_message')
                    : tasks.allTasks.isEmpty
                        ? l10n.tr('empty_message')
                        : l10n.tr('empty_filter_message'),
              ),
            )
          else
            SliverList(delegate: SliverChildListDelegate(rows)),
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
        ],
      ),
    );
  }
}

class _DismissibleTask extends StatelessWidget {
  const _DismissibleTask({
    required this.task,
    required this.subject,
    required this.section,
    required this.onToggle,
    required this.onDeleted,
    required this.onArchiveToggled,
    required this.onTap,
  });

  final Task task;
  final Subject? subject;
  final TaskSection section;
  final VoidCallback onToggle;
  final VoidCallback onDeleted;
  final VoidCallback onArchiveToggled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // Finished and archived tasks have a second swipe: archive or restore.
    final canArchiveOrRestore = task.done;

    Widget swipeBackground({
      required Color color,
      required IconData icon,
      required AlignmentGeometry alignment,
      required EdgeInsetsGeometry padding,
    }) {
      return Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: alignment,
        padding: padding,
        child: Icon(icon, color: color),
      );
    }

    final deleteBackground = swipeBackground(
      color: palette.danger,
      icon: Icons.delete_outline_rounded,
      alignment: AlignmentDirectional.centerEnd,
      padding: const EdgeInsetsDirectional.only(end: 24),
    );

    return Dismissible(
      key: ValueKey(task.id),
      // "End to start" follows the reading direction: it swipes toward the
      // left in English and toward the right in Arabic. "Start to end" is the
      // opposite way and only exists for finished tasks.
      direction: canArchiveOrRestore
          ? DismissDirection.horizontal
          : DismissDirection.endToStart,
      onDismissed: (direction) {
        if (direction == DismissDirection.startToEnd) {
          onArchiveToggled();
        } else {
          onDeleted();
        }
      },
      background: canArchiveOrRestore
          ? swipeBackground(
              color: palette.primary,
              icon: task.archived
                  ? Icons.unarchive_outlined
                  : Icons.archive_outlined,
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsetsDirectional.only(start: 24),
            )
          : deleteBackground,
      secondaryBackground: canArchiveOrRestore ? deleteBackground : null,
      child: TaskTile(
        task: task,
        subject: subject,
        section: section,
        onToggle: onToggle,
        onTap: onTap,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.done,
    required this.total,
    required this.dueToday,
  });

  final int done;
  final int total;
  final int dueToday;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? l10n.tr('greeting_morning')
        : now.hour < 18
            ? l10n.tr('greeting_afternoon')
            : l10n.tr('greeting_evening');

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$greeting · ${l10n.formatLongDate(now)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(color: palette.textMuted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.tr('tasks_title'),
                      style: textTheme.headlineMedium?.copyWith(
                        color: palette.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Tooltip(
                message: l10n.tr('language_button'),
                child: Material(
                  color: palette.surface,
                  shape: CircleBorder(side: BorderSide(color: palette.line)),
                  child: InkWell(
                    key: const Key('language_button'),
                    customBorder: const CircleBorder(),
                    onTap: () => showLanguageSheet(context),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.translate_rounded, color: palette.primary, size: 22),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ProgressCard(done: done, total: total, dueToday: dueToday),
        ],
      ),
    );
  }
}
