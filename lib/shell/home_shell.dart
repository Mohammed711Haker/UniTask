import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_palette.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/subjects/presentation/subjects_screen.dart';
import '../features/tasks/presentation/tasks_screen.dart';
import '../features/tasks/presentation/widgets/add_task_sheet.dart';
import '../features/tasks/presentation/widgets/subject_sheet.dart';

/// The three main sections and the floating bar that switches between them.
///
/// The round button next to the bar adds a task on the Tasks tab and a
/// subject on the Subjects tab. It sits at the end of the row, so it moves to
/// the other side automatically when the language is Arabic.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _onAdd() {
    if (_index == 0) {
      showAddTaskSheet(context);
    } else if (_index == 1) {
      showSubjectSheet(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final canAdd = _index < 2;

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [TasksScreen(), SubjectsScreen(), SettingsScreen()],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: palette.line),
                  ),
                  child: Row(
                    children: [
                      _NavItem(
                        icon: Icons.checklist_rounded,
                        label: l10n.tr('nav_tasks'),
                        selected: _index == 0,
                        onTap: () => setState(() => _index = 0),
                      ),
                      _NavItem(
                        icon: Icons.menu_book_rounded,
                        label: l10n.tr('nav_subjects'),
                        selected: _index == 1,
                        onTap: () => setState(() => _index = 1),
                      ),
                      _NavItem(
                        icon: Icons.tune_rounded,
                        label: l10n.tr('nav_settings'),
                        selected: _index == 2,
                        onTap: () => setState(() => _index = 2),
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: canAdd
                    ? Padding(
                        padding: const EdgeInsetsDirectional.only(start: 12),
                        child: Tooltip(
                          message: l10n.tr(_index == 0 ? 'add_task' : 'subject_new'),
                          child: Material(
                            color: palette.secondary,
                            shape: const CircleBorder(),
                            child: InkWell(
                              key: const Key('add_button'),
                              customBorder: const CircleBorder(),
                              onTap: _onAdd,
                              child: SizedBox(
                                width: 64,
                                height: 64,
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 30,
                                  color: palette.background,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.onPrimarySoft : palette.textMuted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            decoration: BoxDecoration(
              color: selected ? palette.primarySoft : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
