import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/bidi.dart';
import '../../application/tasks_controller.dart';
import '../../domain/task.dart';
import '../due_label.dart';

Color priorityColor(AppPalette palette, TaskPriority priority) {
  return switch (priority) {
    TaskPriority.high => palette.danger,
    TaskPriority.medium => palette.warning,
    TaskPriority.low => palette.secondary,
  };
}

/// One task: a colored priority bar on the start side, an animated check,
/// the title and a quiet line with subject and deadline.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.subject,
    required this.section,
    required this.onToggle,
    this.onTap,
  });

  final Task task;
  final Subject? subject;
  final TaskSection section;
  final VoidCallback onToggle;

  /// Opens the editor.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();

    final dueColor = switch (section) {
      TaskSection.overdue => palette.danger,
      TaskSection.today => palette.warning,
      _ => palette.textMuted,
    };

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(offset: Offset(0, (1 - value) * 10), child: child),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: DecoratedBox(
          // The hairline is drawn on top so the ink splash cannot hide it.
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(color: palette.line),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Material(
            color: palette.surface,
            child: InkWell(
              onTap: onTap,
              child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Priority bar: sits on the start side, so it mirrors in RTL.
                Container(width: 4, color: priorityColor(palette, task.priority)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 16, 6),
                    child: Row(
                      children: [
                        _CheckButton(
                          key: ValueKey('check_${task.id}'),
                          done: task.done,
                          onTap: onToggle,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                style: (textTheme.bodyLarge ?? const TextStyle()).copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: task.done ? palette.textMuted : palette.text,
                                  decoration: task.done
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                                child: Text(
                                  bidiIsolate(task.title),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  if (subject != null) ...[
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: palette.subjectColor(subject!.colorIndex),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        bidiIsolate(subject!.name),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: palette.textMuted,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                  ],
                                  if (!task.done)
                                    Flexible(
                                      child: Text(
                                        dueLabel(l10n, task.dueAt, now),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: dueColor,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckButton extends StatelessWidget {
  const _CheckButton({super.key, required this.done, required this.onTap});

  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      checked: done,
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? palette.primary : Colors.transparent,
              border: Border.all(
                color: done ? palette.primary : palette.textMuted.withValues(alpha: 0.6),
                width: 2,
              ),
            ),
            child: AnimatedScale(
              duration: const Duration(milliseconds: 200),
              scale: done ? 1 : 0,
              curve: Curves.easeOutBack,
              child: Icon(Icons.check_rounded, size: 17, color: palette.onPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
