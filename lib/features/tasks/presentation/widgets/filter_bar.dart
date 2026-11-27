import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_palette.dart';
import '../../application/tasks_controller.dart';

/// All / Today / Upcoming / Done / Archive. Scrolls sideways if the labels are long
/// (Indonesian and Arabic can be wider than English).
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.selected, required this.onSelected});

  final TaskFilter selected;
  final ValueChanged<TaskFilter> onSelected;

  String _label(AppLocalizations l10n, TaskFilter filter) {
    return switch (filter) {
      TaskFilter.all => l10n.tr('filter_all'),
      TaskFilter.today => l10n.tr('filter_today'),
      TaskFilter.upcoming => l10n.tr('filter_upcoming'),
      TaskFilter.done => l10n.tr('filter_done'),
      TaskFilter.archived => l10n.tr('filter_archived'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 4),
      child: Row(
        children: [
          for (final filter in TaskFilter.values)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                label: Text(_label(l10n, filter)),
                selected: selected == filter,
                showCheckmark: false,
                onSelected: (_) => onSelected(filter),
                backgroundColor: palette.surface,
                selectedColor: palette.primarySoft,
                side: BorderSide(
                  color: selected == filter ? palette.primary : palette.line,
                ),
                labelStyle: TextStyle(
                  color: selected == filter ? palette.onPrimarySoft : palette.text,
                  fontWeight: selected == filter ? FontWeight.w700 : FontWeight.w500,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
        ],
      ),
    );
  }
}
