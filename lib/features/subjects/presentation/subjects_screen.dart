import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/bidi.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/presentation/widgets/empty_state.dart';

/// The list of subjects (courses). Each card shows its color and how many
/// tasks belong to it. Adding is done with the round button of the shell.
class SubjectsScreen extends StatelessWidget {
  const SubjectsScreen({super.key});

  Future<void> _confirmDelete(BuildContext context, Subject subject) async {
    final l10n = context.l10n;
    final tasks = context.tasks;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.tr('subject_delete_title')),
        content: Text(l10n.tr('subject_delete_message', {'name': bidiIsolate(subject.name)})),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.tr('cancel')),
          ),
          TextButton(
            key: const Key('confirm_delete_subject'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: dialogContext.palette.danger),
            child: Text(l10n.tr('delete')),
          ),
        ],
      ),
    );
    if (ok == true) await tasks.deleteSubject(subject);
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.tasks;
    final l10n = context.l10n;
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final subjects = tasks.subjects;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 12),
              child: Text(
                l10n.tr('subjects_title'),
                style: textTheme.headlineMedium?.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (subjects.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.school_rounded,
                title: l10n.tr('subjects_empty_title'),
                message: l10n.tr('subjects_empty_message'),
              ),
            )
          else
            SliverList.separated(
              itemCount: subjects.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final subject = subjects[index];
                final count = tasks.taskCountOf(subject);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: palette.line),
                    ),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 6, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: palette.subjectColor(subject.colorIndex),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.menu_book_rounded,
                              color: Color(0xFF1E2B2D),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bidiIsolate(subject.name),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleMedium?.copyWith(
                                    color: palette.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.plural('subject_tasks', count),
                                  style: textTheme.bodySmall?.copyWith(
                                    color: palette.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.tr('delete'),
                            onPressed: () => _confirmDelete(context, subject),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: palette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
        ],
      ),
    );
  }
}
