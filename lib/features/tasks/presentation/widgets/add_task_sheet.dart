import 'package:flutter/material.dart';

import '../../../../app/app_scope.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_palette.dart';
import '../../domain/task.dart';
import 'subject_sheet.dart';

/// Opens the task sheet: empty for a new task, filled when [existing] is given.
Future<void> showAddTaskSheet(BuildContext context, {Task? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.palette.background,
    builder: (_) => AddTaskSheet(existing: existing),
  );
}

class AddTaskSheet extends StatefulWidget {
  const AddTaskSheet({super.key, this.existing});

  final Task? existing;

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

enum _DueChoice { today, tomorrow, nextWeek, custom }

class _AddTaskSheetState extends State<AddTaskSheet> {
  late final TextEditingController _title;
  String? _subjectId;
  _DueChoice _due = _DueChoice.tomorrow;
  DateTime? _customDate;
  TimeOfDay _time = const TimeOfDay(hour: 23, minute: 59);
  TaskPriority _priority = TaskPriority.medium;
  bool _showError = false;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final task = widget.existing;
    _title = TextEditingController(text: task?.title ?? '');
    if (task != null) {
      _subjectId = task.subjectId;
      _priority = task.priority;
      _due = _DueChoice.custom;
      _customDate = DateTime(task.dueAt.year, task.dueAt.month, task.dueAt.day);
      _time = TimeOfDay(hour: task.dueAt.hour, minute: task.dueAt.minute);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  DateTime _dueDate() {
    final now = DateTime.now();
    if (_due == _DueChoice.custom && _customDate != null) {
      final d = _customDate!;
      return DateTime(d.year, d.month, d.day, _time.hour, _time.minute);
    }
    final days = switch (_due) {
      _DueChoice.today => 0,
      _DueChoice.tomorrow => 1,
      _ => 7,
    };
    return DateTime(now.year, now.month, now.day + days, 23, 59);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _customDate ?? today.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(today) ? today : initial,
      // An old task being edited may already be late; allow its own date too.
      firstDate: initial.isBefore(today) ? initial : today,
      lastDate: today.add(const Duration(days: 365 * 3)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _customDate = picked;
      _due = _DueChoice.custom;
    });
  }

  Future<void> _newSubject() async {
    final subject = await showSubjectSheet(context);
    if (subject != null && mounted) {
      setState(() {
        _subjectId = subject.id;
        _showError = false;
      });
    }
  }

  Future<void> _save() async {
    final tasks = context.tasks;
    final subjectId = _subjectId ?? (tasks.subjects.isEmpty ? null : tasks.subjects.first.id);
    if (_title.text.trim().isEmpty || subjectId == null) {
      setState(() => _showError = true);
      return;
    }
    final navigator = Navigator.of(context);
    final existing = widget.existing;
    if (existing == null) {
      await tasks.add(
        title: _title.text,
        subjectId: subjectId,
        dueAt: _dueDate(),
        priority: _priority,
      );
    } else {
      await tasks.update(existing.copyWith(
        title: _title.text.trim(),
        subjectId: subjectId,
        dueAt: _dueDate(),
        priority: _priority,
      ));
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final tasks = context.tasks;
    final textTheme = Theme.of(context).textTheme;
    // Fall back to the first subject if the chosen one no longer exists.
    final chosen = tasks.subjects.any((s) => s.id == _subjectId) ? _subjectId : null;
    final subjectId = chosen ?? (tasks.subjects.isEmpty ? null : tasks.subjects.first.id);

    Widget label(String key) => Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 10),
          child: Text(
            l10n.tr(key),
            style: textTheme.titleSmall?.copyWith(
              color: palette.text,
              fontWeight: FontWeight.w700,
            ),
          ),
        );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.tr(_editing ? 'edit_task' : 'new_task'),
              style: textTheme.headlineSmall?.copyWith(
                color: palette.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _title,
              autofocus: true,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_showError) setState(() => _showError = false);
              },
              decoration: InputDecoration(
                labelText: l10n.tr('task_title_label'),
                hintText: l10n.tr('task_title_hint'),
                counterText: '',
                filled: true,
                fillColor: palette.surface,
                errorText: _showError && _title.text.trim().isEmpty
                    ? l10n.tr('error_title_required')
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: palette.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: palette.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: palette.primary, width: 1.6),
                ),
              ),
            ),
            label('task_subject'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final subject in tasks.subjects)
                  ChoiceChip(
                    label: Text(subject.name),
                    avatar: CircleAvatar(
                      radius: 5,
                      backgroundColor: palette.subjectColor(subject.colorIndex),
                    ),
                    selected: subjectId == subject.id,
                    showCheckmark: false,
                    selectedColor: palette.primarySoft,
                    backgroundColor: palette.surface,
                    side: BorderSide(
                      color: subjectId == subject.id ? palette.primary : palette.line,
                    ),
                    onSelected: (_) => setState(() => _subjectId = subject.id),
                  ),
                ActionChip(
                  key: const Key('new_subject_chip'),
                  avatar: Icon(Icons.add_rounded, size: 18, color: palette.primary),
                  label: Text(l10n.tr('subject_new')),
                  backgroundColor: palette.surface,
                  side: BorderSide(color: palette.line),
                  onPressed: _newSubject,
                ),
              ],
            ),
            if (_showError && subjectId == null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.tr('error_subject_required'),
                  style: textTheme.bodySmall?.copyWith(color: palette.danger),
                ),
              ),
            label('task_due'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in [
                  (_DueChoice.today, 'due_today'),
                  (_DueChoice.tomorrow, 'due_tomorrow'),
                  (_DueChoice.nextWeek, 'due_next_week'),
                ])
                  ChoiceChip(
                    label: Text(l10n.tr(entry.$2)),
                    selected: _due == entry.$1,
                    showCheckmark: false,
                    selectedColor: palette.primarySoft,
                    backgroundColor: palette.surface,
                    side: BorderSide(
                      color: _due == entry.$1 ? palette.primary : palette.line,
                    ),
                    onSelected: (_) => setState(() => _due = entry.$1),
                  ),
                ChoiceChip(
                  key: const Key('due_custom_chip'),
                  avatar: Icon(Icons.event_rounded, size: 18, color: palette.primary),
                  label: Text(
                    _customDate == null
                        ? l10n.tr('due_pick')
                        : l10n.formatDate(_customDate!),
                  ),
                  selected: _due == _DueChoice.custom,
                  showCheckmark: false,
                  selectedColor: palette.primarySoft,
                  backgroundColor: palette.surface,
                  side: BorderSide(
                    color: _due == _DueChoice.custom ? palette.primary : palette.line,
                  ),
                  onSelected: (_) => _pickDate(),
                ),
              ],
            ),
            label('task_priority'),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<TaskPriority>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: TaskPriority.low,
                    label: Text(l10n.tr('priority_low')),
                  ),
                  ButtonSegment(
                    value: TaskPriority.medium,
                    label: Text(l10n.tr('priority_medium')),
                  ),
                  ButtonSegment(
                    value: TaskPriority.high,
                    label: Text(l10n.tr('priority_high')),
                  ),
                ],
                selected: {_priority},
                onSelectionChanged: (selection) =>
                    setState(() => _priority = selection.first),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('task_save'),
                onPressed: _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: palette.primary,
                  foregroundColor: palette.onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(
                  l10n.tr('save'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
