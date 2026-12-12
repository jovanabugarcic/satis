import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';
import '../models/student_work.dart';
import '../models/thesis_submission.dart';
import '../services/demo_auth_service.dart';
import '../services/demo_workspace.dart';
import '../services/thesis_document_picker.dart';
import 'student_chapter_screen.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({
    required this.work,
    required this.onExit,
    this.onSignIn,
    this.student,
    this.thesisDocumentPicker,
    this.workspace,
    required this.onOpenNotifications,
    required this.onOpenObligations,
    required this.bottomNavigationBar,
    super.key,
  });

  final StudentWork work;
  final DemoUser? student;
  final ThesisDocumentPicker? thesisDocumentPicker;
  final DemoWorkspace? workspace;
  final VoidCallback onExit;
  final VoidCallback? onSignIn;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenObligations;
  final Widget bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    //pomocu context-a se pristupa temama i stilovima aplikacije, a zatim se kreira Scaffold koji sadrži SafeArea i SingleChildScrollView za prikaz sadržaja ekrana
    final student = this.student;
    final pickDocument = thesisDocumentPicker;
    final workspace = this.workspace;
    return Scaffold(
      bottomNavigationBar: bottomNavigationBar,
      body: SafeArea(
        //SafeArea je widget koji osigurava da sadržaj ekrana ne bude preklopljen status barom, notch-om ili drugim sistemskim elementima
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BrandHeader(
                onOpenNotifications: onOpenNotifications,
                onExit: onExit,
                onSignIn: onSignIn,
                exitTooltip: student == null
                    ? 'Povratak na početni ekran'
                    : 'Odjavi se',
              ),
              const SizedBox(height: 28),
              if (student != null)
                _StudentOverview(
                  work: work,
                  name: student.name,
                  mentorName: workspace?.mentorForStudent(student)?.name,
                  onOpenObligations: onOpenObligations,
                  submissionPanel: pickDocument != null && workspace != null
                      ? _StudentThesisWorkflow(
                          work: work,
                          student: student,
                          workspace: workspace,
                          pickDocument: pickDocument,
                        )
                      : null,
                )
              else
                _GuestOverview(onOpenObligations: onOpenObligations),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuestOverview extends StatelessWidget {
  const _GuestOverview({required this.onOpenObligations});

  final VoidCallback onOpenObligations;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Master rad · UX psihologija',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 6),
        Text(
          'Preopterećenost izborom u onboardingu',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 20),
        const Row(
          children: [
            Expanded(
              child: _Metric(value: '2/5', label: 'poglavlja'),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _Metric(value: '3', label: 'obavezne'),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _Metric(value: '38', label: 'dana'),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const _StatusPanel(),
        const SizedBox(height: 12),
        _NextStepPanel(onTap: onOpenObligations),
        const SizedBox(height: 26),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Poglavlja', style: Theme.of(context).textTheme.titleMedium),
            Text('2 od 5', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 10),
        const _ChapterRow(name: 'Uvod', progress: '5/5', closed: true),
        const SizedBox(height: 8),
        const _ChapterRow(name: 'Metod', progress: '4/4', closed: true),
        const SizedBox(height: 8),
        const _ChapterRow(name: 'Rezultati', progress: '2/5'),
      ],
    );
  }
}

class _BrandHeader extends StatelessWidget {
  //gornji deo ekrana sa logom i notifikacijama
  const _BrandHeader({
    required this.onOpenNotifications,
    required this.onExit,
    required this.exitTooltip,
    this.onSignIn,
  });

  final VoidCallback onOpenNotifications;
  final VoidCallback onExit;
  final String exitTooltip;
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_outline,
          color: SatisPalette.ink,
          size: 27,
        ),
        const SizedBox(width: 8),
        Text(
          'satis',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontSize: 22, letterSpacing: -0.8),
        ),
        const Spacer(),
        IconButton(
          onPressed: onOpenNotifications,
          tooltip: 'Obaveštenja',
          icon: const Icon(Icons.notifications_none),
        ),
        if (onSignIn != null)
          IconButton(
            onPressed: onSignIn,
            tooltip: 'Prijavi se',
            icon: const Icon(Icons.login),
          ),
        IconButton(
          onPressed: onExit,
          tooltip: exitTooltip,
          icon: const Icon(Icons.logout),
        ),
      ],
    );
  }
}

class _StudentOverview extends StatelessWidget {
  const _StudentOverview({
    required this.work,
    required this.name,
    required this.mentorName,
    required this.onOpenObligations,
    this.submissionPanel,
  });

  final StudentWork work;
  final String name;
  final String? mentorName;
  final VoidCallback onOpenObligations;
  final Widget? submissionPanel;

  Future<void> _editProject(BuildContext context) async {
    final project = await showDialog<({String title, DateTime? dueDate})>(
      context: context,
      builder: (context) =>
          _ProjectFormDialog(title: work.title, dueDate: work.dueDate),
    );
    if (project == null || !context.mounted) return;
    work.updateProject(title: project.title, dueDate: project.dueDate);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final obligations = work.obligations;
    final completed = obligations.where((item) => item.isCompleted).length;
    final total = obligations.length;
    final dueDate = work.dueDate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Student', style: theme.bodySmall),
        const SizedBox(height: 6),
        Text(name, style: theme.headlineSmall),
        const SizedBox(height: 24),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Završni rad', style: theme.bodySmall),
                const SizedBox(height: 6),
                Text(
                  work.title.isEmpty ? 'Tvoj završni rad' : work.title,
                  style: theme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  dueDate == null
                      ? 'Rok predaje nije unet.'
                      : 'Rok predaje: ${_formatProjectDate(dueDate)}',
                  style: theme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  mentorName == null
                      ? 'Mentor još nije dodeljen.'
                      : 'Mentor · $mentorName',
                  style: theme.bodyMedium,
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => _editProject(context),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(work.title.isEmpty ? 'Dodaj rad' : 'Uredi rad'),
                ),
              ],
            ),
          ),
        ),
        if (submissionPanel case final panel?) ...[
          const SizedBox(height: 20),
          panel,
        ],
        const SizedBox(height: 20),
        Text('Napredak', style: theme.titleMedium),
        const SizedBox(height: 8),
        Text('$completed od $total obaveza završeno', style: theme.bodyMedium),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: total == 0 ? 0 : completed / total),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: onOpenObligations,
          icon: const Icon(Icons.checklist_outlined),
          label: const Text('Otvori obaveze'),
        ),
      ],
    );
  }
}

class _StudentThesisWorkflow extends StatelessWidget {
  const _StudentThesisWorkflow({
    required this.work,
    required this.student,
    required this.workspace,
    required this.pickDocument,
  });

  final StudentWork work;
  final DemoUser student;
  final DemoWorkspace workspace;
  final ThesisDocumentPicker pickDocument;

  Future<void> _addChapter(BuildContext context) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const _ChapterTitleDialog(),
    );
    if (title == null || !context.mounted) return;
    if (!workspace.addChapter(student, title)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Već postoji celina sa tim nazivom.')),
      );
    }
  }

  String _chapterNextStep(ThesisChapter chapter) {
    final title = '„${chapter.title}“';
    return switch (chapter.latest?.status) {
      ThesisSubmissionStatus.pending => 'Mentor pregleda poglavlje $title',
      ThesisSubmissionStatus.changesRequested =>
        chapter.openCorrections == 0
            ? 'Pripremi sledeću verziju poglavlja $title'
            : 'Poglavlje $title · obavezne izmene: ${chapter.openCorrections}',
      ThesisSubmissionStatus.revisionLimitReached =>
        'Dogovori naredni korak sa mentorom za $title',
      null =>
        chapter.criteriaConfirmed
            ? 'Pripremi prvu predaju poglavlja $title'
            : chapter.proposedBy == ThesisParticipant.student
            ? 'Mentor treba da potvrdi kriterijume za $title'
            : chapter.awaitsConfirmationFrom(ThesisParticipant.student)
            ? 'Potvrdi kriterijume za $title'
            : 'Dogovorite kriterijume za $title',
      ThesisSubmissionStatus.approved => 'Pregledaj zatvoreno poglavlje $title',
    };
  }

  void _openChapter(BuildContext context, ThesisChapter chapter) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentChapterScreen(
          work: work,
          chapter: chapter,
          student: student,
          workspace: workspace,
          pickDocument: pickDocument,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final chapters = work.chapters;
    final open = chapters.where((chapter) => !chapter.isClosed).toList();
    final closed = chapters.where((chapter) => chapter.isClosed);
    final outstanding = open.fold(
      0,
      (count, chapter) => count + chapter.openCorrections,
    );
    final next = open.isEmpty
        ? null
        : open.firstWhere(
            (chapter) =>
                chapter.latest?.status ==
                    ThesisSubmissionStatus.changesRequested ||
                chapter.awaitsConfirmationFrom(ThesisParticipant.student),
            orElse: () => open.firstWhere(
              (chapter) => chapter.latest == null,
              orElse: () => open.first,
            ),
          );
    final days = daysUntilThesisDeadline(work.dueDate);
    final daysLabel = days == null
        ? 'dana do roka'
        : days < 0
        ? 'dana od isteka'
        : 'dana do roka';

    Widget chapterRow(ThesisChapter chapter) {
      return Card(
        color: chapter.isClosed
            ? SatisPalette.closedBackground
            : SatisPalette.surface,
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Icon(
            chapter.isClosed
                ? Icons.check_circle_outline
                : Icons.article_outlined,
            color: chapter.isClosed
                ? SatisPalette.closedText
                : SatisPalette.ink,
          ),
          title: Text(chapter.title),
          subtitle: Text(
            chapter.criteria.isEmpty
                ? chapter.progressLabel
                : '${chapter.progressLabel} · ${chapter.fulfilledCriteria}/${chapter.criteria.length} kriterijuma',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _openChapter(context, chapter),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Metric(
                value: '${closed.length}/${chapters.length}',
                label: 'poglavlja zatvoreno',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Metric(value: '$outstanding', label: 'obavezne izmene'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Metric(
                value: days == null ? '—' : '${days.abs()}',
                label: daysLabel,
              ),
            ),
          ],
        ),
        if (next != null) ...[
          const SizedBox(height: 12),
          _NextStepPanel(
            title: _chapterNextStep(next),
            onTap: () => _openChapter(context, next),
          ),
        ],
        const SizedBox(height: 18),
        Text('Poglavlja', style: theme.titleMedium),
        const SizedBox(height: 8),
        for (final chapter in open) chapterRow(chapter),
        if (closed.isNotEmpty) ...[
          Text('Zatvorena poglavlja', style: theme.titleSmall),
          const SizedBox(height: 8),
          for (final chapter in closed) chapterRow(chapter),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _addChapter(context),
            icon: const Icon(Icons.add),
            label: const Text('Dodaj poglavlje'),
          ),
        ),
        const SizedBox(height: 12),
        StudentSubmissionPanel(
          work: work,
          chapter: work.wholeThesis,
          student: student,
          workspace: workspace,
          pickDocument: pickDocument,
        ),
      ],
    );
  }
}

class _ChapterTitleDialog extends StatefulWidget {
  const _ChapterTitleDialog();

  @override
  State<_ChapterTitleDialog> createState() => _ChapterTitleDialogState();
}

class _ChapterTitleDialogState extends State<_ChapterTitleDialog> {
  final _formKey = GlobalKey<FormState>();
  String _title = '';

  void _save() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_title.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Dodaj poglavlje'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Naziv poglavlja'),
          onChanged: (value) => _title = value,
          onFieldSubmitted: (_) => _save(),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Unesi naziv poglavlja.'
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Otkaži'),
        ),
        FilledButton(onPressed: _save, child: const Text('Dodaj')),
      ],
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

class _StatusPanel extends StatelessWidget {
  //prikazuje status rada sa informacijama o planu i roku
  const _StatusPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SatisPalette.sage,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status rada',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: SatisPalette.ink),
          ),
          const SizedBox(height: 5),
          Text(
            'U planu',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 4),
          Text(
            'Rok 14. decembar · bez kašnjenja',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: SatisPalette.ink),
          ),
        ],
      ),
    );
  }
}

class _NextStepPanel extends StatelessWidget {
  //prikazuje sledeći korak sa informacijama o obavezama i linkom za otvaranje poglavlja
  const _NextStepPanel({
    required this.onTap,
    this.title = '3 obavezne izmene u poglavlju Rezultati',
  });

  final VoidCallback onTap;
  final String title;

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
                'Otvori poglavlje  →',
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

class _ChapterRow extends StatelessWidget {
  //prikazuje red sa informacijama o poglavlju, uključujući naziv, napredak i status zatvorenosti
  const _ChapterRow({
    required this.name,
    required this.progress,
    this.closed = false,
  });

  final String name;
  final String progress;
  final bool closed;

  @override
  Widget build(BuildContext context) {
    final background = closed
        ? SatisPalette.closedBackground
        : SatisPalette.surface;
    final foreground = closed ? SatisPalette.closedText : SatisPalette.ink;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            closed ? Icons.check_circle_outline : Icons.radio_button_unchecked,
            color: closed ? SatisPalette.closedText : SatisPalette.mutedText,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground),
            ),
          ),
          Text(
            progress,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
