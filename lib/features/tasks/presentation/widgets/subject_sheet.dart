import 'package:flutter/material.dart';

import '../../../../app/app_scope.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_palette.dart';
import '../../domain/task.dart';

/// Opens the "New subject" sheet. Returns the created subject, or `null` if
/// the sheet was closed without saving.
Future<Subject?> showSubjectSheet(BuildContext context) {
  return showModalBottomSheet<Subject>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.palette.background,
    builder: (_) => const SubjectSheet(),
  );
}

class SubjectSheet extends StatefulWidget {
  const SubjectSheet({super.key});

  @override
  State<SubjectSheet> createState() => _SubjectSheetState();
}

class _SubjectSheetState extends State<SubjectSheet> {
  final TextEditingController _name = TextEditingController();
  int _colorIndex = 0;
  bool _showError = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _showError = true);
      return;
    }
    final navigator = Navigator.of(context);
    final subject = await context.tasks.addSubject(
      name: _name.text,
      colorIndex: _colorIndex,
    );
    navigator.pop(subject);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.tr('subject_new'),
              style: textTheme.headlineSmall?.copyWith(
                color: palette.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              key: const Key('subject_name_field'),
              controller: _name,
              autofocus: true,
              maxLength: 60,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) {
                if (_showError) setState(() => _showError = false);
              },
              decoration: InputDecoration(
                labelText: l10n.tr('subject_name_label'),
                hintText: l10n.tr('subject_name_hint'),
                counterText: '',
                filled: true,
                fillColor: palette.surface,
                errorText: _showError ? l10n.tr('error_name_required') : null,
                border: border(palette.line),
                enabledBorder: border(palette.line),
                focusedBorder: border(palette.primary, 1.6),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 22, bottom: 10),
              child: Text(
                l10n.tr('subject_color'),
                style: textTheme.titleSmall?.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < palette.subjectColors.length; i++)
                  GestureDetector(
                    onTap: () => setState(() => _colorIndex = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: palette.subjectColor(i),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _colorIndex == i ? palette.text : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: _colorIndex == i
                          ? const Icon(Icons.check_rounded, color: Color(0xFF1E2B2D))
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('subject_save'),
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
