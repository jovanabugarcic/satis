import 'package:flutter/material.dart';

import '../../core/theme/satis_palette.dart';
import '../../models/student_work.dart';
import '../../models/thesis_submission.dart';
import 'student_chapter_screen.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({
    required this.work,
    required this.studentName,
    required this.mentorName,
    required this.onOpenMentors,
    required this.onOpenChapter,
    required this.onOpenChapters,
    super.key,
  });

  final StudentWork work;
  final String studentName;
  final String? mentorName;
  final VoidCallback onOpenMentors;
  final ValueChanged<ThesisChapter> onOpenChapter;
  final VoidCallback onOpenChapters;

  Future<void> _editProject(BuildContext context) async {
    final project = await showDialog<({String title, DateTime? dueDate})>(
      context: context,
      builder: (_) =>
          _ProjectFormDialog(title: work.title, dueDate: work.dueDate),
    );
    if (project == null || !context.mounted) return;
    work.updateProject(title: project.title, dueDate: project.dueDate);
  }

  String _chapterNextStep(ThesisChapter chapter) {
    final name = '„${chapter.title}“';
    return switch (chapter.latest?.status) {
      ThesisSubmissionStatus.pending => 'Mentor pregleda $name',
      ThesisSubmissionStatus.changesRequested =>
        'Pripremi sledeću verziju za $name',
      ThesisSubmissionStatus.revisionLimitReached =>
        'Dogovori naredni korak sa mentorom za $name',
      null =>
        chapter.hasCriteria
            ? 'Pripremi prvi PDF za $name'
            : 'Sačekaj da mentor postavi kriterijume za $name',
      ThesisSubmissionStatus.approved => 'Pregledaj zatvoreno poglavlje $name',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final chapters = work.chapters;
    final closedCount = chapters.where((chapter) => chapter.isClosed).length;
    final tasks = work.criterionTasks.toList();
    final corrections = tasks.where(
      (task) => task.status == CriterionTaskStatus.changesRequested,
    );
    final pendingTasks = tasks
        .where(
          (task) =>
              task.status == CriterionTaskStatus.prepare ||
              task.status == CriterionTaskStatus.changesRequested,
        )
        .length;
    final open = chapters.where((chapter) => !chapter.isClosed).toList();
    final next = corrections.isNotEmpty
        ? corrections.first.chapter
        : open.isEmpty
        ? null
        : open.firstWhere(
            (chapter) =>
                chapter.latest?.status ==
                    ThesisSubmissionStatus.changesRequested ||
                (chapter.latest == null && chapter.hasCriteria),
            orElse: () => open.firstWhere(
              (chapter) => chapter.latest == null,
              orElse: () => open.first,
            ),
          );
    final nextCorrectionCount = corrections
        .where((item) => item.chapter == next)
        .length;
    final dueDate = work.dueDate;
    final days = daysUntilThesisDeadline(dueDate);

    final allApproved = chapters.isNotEmpty && closedCount == chapters.length;
    return ColoredBox(
      color: allApproved ? SatisPalette.closedBackground : Colors.transparent,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text(studentName, style: theme.bodyMedium),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    work.title.isEmpty ? 'Završni rad' : work.title,
                    style: theme.headlineSmall,
                  ),
                  if (dueDate != null) ...[
                    const SizedBox(height: 4),
                    Text('Rok predaje · ${_formatProjectDate(dueDate)}'),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    mentorName == null
                        ? 'Mentor još nije dodeljen.'
                        : 'Mentor · $mentorName',
                  ),
                  if (mentorName == null)
                    FilledButton.tonalIcon(
                      onPressed: onOpenMentors,
                      icon: const Icon(Icons.person_search_outlined),
                      label: const Text('Pronađi mentora'),
                    ),
                  TextButton.icon(
                    onPressed: () => _editProject(context),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(work.title.isEmpty ? 'Dodaj rad' : 'Uredi rad'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Metric(
                  value: '$closedCount/${chapters.length}',
                  label: 'zatvorena poglavlja',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Metric(
                  value: '$pendingTasks',
                  label: 'za pripremu ili izmenu',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Metric(
                  value: days == null ? '—' : '${days.abs()}',
                  label: days != null && days < 0
                      ? 'dana od isteka'
                      : 'dana do roka',
                ),
              ),
            ],
          ),
          if (next != null) ...[
            const SizedBox(height: 14),
            _NextStepPanel(
              title: nextCorrectionCount > 0
                  ? '„${next.title}“ · obavezne izmene: $nextCorrectionCount'
                  : _chapterNextStep(next),
              actionLabel: 'Otvori poglavlje',
              onTap: () => onOpenChapter(next),
            ),
          ] else if (chapters.isEmpty) ...[
            const SizedBox(height: 14),
            _NextStepPanel(
              title: 'Dodaj prvo poglavlje rada',
              actionLabel: 'Otvori rad',
              onTap: onOpenChapters,
            ),
          ] else ...[
            const SizedBox(height: 14),
            Card(
              color: SatisPalette.surface,
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(
                  Icons.check_circle_outline,
                  color: SatisPalette.closedText,
                ),
                title: const Text('Svi delovi rada su odobreni.'),
                subtitle: const Text('Otvori rad'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onOpenChapters,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _formatProjectDate(DateTime date) =>
    '${date.day}. ${date.month}. ${date.year}.';

class _ProjectFormDialog extends StatefulWidget {
  const _ProjectFormDialog({required this.title, required this.dueDate});

  final String title;
  final DateTime? dueDate;

  @override
  State<_ProjectFormDialog> createState() => _ProjectFormDialogState();
}

class _ProjectFormDialogState extends State<_ProjectFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(text: widget.title);
  late DateTime? _dueDate = widget.dueDate;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _chooseDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (date == null || !mounted) return;
    setState(() => _dueDate = date);
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context)
        .pop((title: _titleController.text.trim(), dueDate: _dueDate));
  }

  @override
  Widget build(BuildContext context) {
    final dueDate = _dueDate;
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.title.isEmpty ? 'Dodaj završni rad' : 'Uredi završni rad',
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _titleController,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Naziv završnog rada',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Unesi naziv završnog rada.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: _chooseDeadline,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                dueDate == null
                    ? 'Izaberi rok predaje'
                    : _formatProjectDate(dueDate),
              ),
            ),
            if (dueDate != null)
              TextButton(
                onPressed: () => setState(() => _dueDate = null),
                child: const Text('Ukloni rok'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Otkaži'),
        ),
        FilledButton(onPressed: _save, child: const Text('Sačuvaj')),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  //prikazuje metriku sa vrednošću i labelom
  const _Metric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: SatisPalette.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        //za prikazivanje vrednosti i labela u metriki
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontFamily: 'Geist Mono', fontSize: 21),
          ),
          const SizedBox(height: 3),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _NextStepPanel extends StatelessWidget {
  //prikazuje sledeći korak sa informacijama o obavezama i linkom za otvaranje poglavlja
  const _NextStepPanel({
    required this.onTap,
    required this.title,
    required this.actionLabel,
  });

  final VoidCallback onTap;
  final String title;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SatisPalette.apricot,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sledeći korak',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: SatisPalette.ink),
              ),
              const SizedBox(height: 5),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              Text(
                '$actionLabel  →',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
