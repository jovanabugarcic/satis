import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';
import '../models/student_work.dart';
import '../services/thesis_document_picker.dart';
import 'thesis_document_screen.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({
    required this.work,
    required this.onExit,
    this.onSignIn,
    this.studentName,
    this.thesisDocumentPicker,
    this.onSubmitThesis,
    required this.onOpenNotifications,
    required this.onOpenObligations,
    required this.bottomNavigationBar,
    super.key,
  });

  final StudentWork work;
  final String? studentName;
  final ThesisDocumentPicker? thesisDocumentPicker;
  final bool Function(PickedThesisDocument)? onSubmitThesis;
  final VoidCallback onExit;
  final VoidCallback? onSignIn;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenObligations;
  final Widget bottomNavigationBar;

  @override
  Widget build(BuildContext context) {//pomocu context-a se pristupa temama i stilovima aplikacije, a zatim se kreira Scaffold koji sadrži SafeArea i SingleChildScrollView za prikaz sadržaja ekrana
    final name = studentName;
    final pickDocument = thesisDocumentPicker;
    final submitThesis = onSubmitThesis;
    return Scaffold(
      bottomNavigationBar: bottomNavigationBar,
      body: SafeArea(//SafeArea je widget koji osigurava da sadržaj ekrana ne bude preklopljen status barom, notch-om ili drugim sistemskim elementima
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BrandHeader(
                onOpenNotifications: onOpenNotifications,
                onExit: onExit,
                onSignIn: onSignIn,
                exitTooltip: name == null ? 'Povratak na početni ekran' : 'Odjavi se',
              ),
              const SizedBox(height: 28),
              if (name != null)
                _StudentOverview(
                  work: work,
                  name: name,
                  onOpenObligations: onOpenObligations,
                  submissionPanel: pickDocument != null && submitThesis != null
                      ? _ThesisSubmissionPanel(
                          work: work,
                          pickDocument: pickDocument,
                          onSubmit: submitThesis,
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
            Expanded(child: _Metric(value: '2/5', label: 'poglavlja')),
            SizedBox(width: 10),
            Expanded(child: _Metric(value: '3', label: 'obavezne')),
            SizedBox(width: 10),
            Expanded(child: _Metric(value: '38', label: 'dana')),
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

class _BrandHeader extends StatelessWidget { //gornji deo ekrana sa logom i notifikacijama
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
        const Icon(Icons.check_circle_outline, color: SatisPalette.ink, size: 27),
        const SizedBox(width: 8),
        Text(
          'satis',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 22,
                letterSpacing: -0.8,
              ),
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
    required this.onOpenObligations,
    this.submissionPanel,
  });

  final StudentWork work;
  final String name;
  final VoidCallback onOpenObligations;
  final Widget? submissionPanel;

  Future<void> _editProject(BuildContext context) async {
    final project = await showDialog<({String title, DateTime? dueDate})>(
      context: context,
      builder: (context) => _ProjectFormDialog(
        title: work.title,
        dueDate: work.dueDate,
      ),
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

class _ThesisSubmissionPanel extends StatefulWidget {
  const _ThesisSubmissionPanel({
    required this.work,
    required this.pickDocument,
    required this.onSubmit,
  });

  final StudentWork work;
  final ThesisDocumentPicker pickDocument;
  final bool Function(PickedThesisDocument) onSubmit;

  @override
  State<_ThesisSubmissionPanel> createState() => _ThesisSubmissionPanelState();
}

class _ThesisSubmissionPanelState extends State<_ThesisSubmissionPanel> {
  bool _isPicking = false;

  Future<void> _pickAndSubmit() async {
    if (_isPicking) return;
    setState(() => _isPicking = true);

    try {
      final document = await widget.pickDocument();
      if (document == null || !mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Potvrdi predaju'),
          content: Text(
            'Želiš li da predaš „${document.fileName}“ mentoru na pregled?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Otkaži'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Predaj'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;

      final submitted = widget.onSubmit(document);
      _showMessage(
        submitted
            ? 'Rad je predat na pregled.'
            : 'Predaja nije uspela. Proveri PDF i pokušaj ponovo.',
      );
    } on FormatException catch (error) {
      if (mounted) _showMessage(error.message);
    } on Exception {
      if (mounted) {
        _showMessage('PDF nije moguće učitati. Pokušaj ponovo.');
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final submissions = widget.work.submissions;
    final comments = widget.work.comments;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Predaja rada', style: theme.titleMedium),
            if (submissions.isEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Izaberi PDF završnog rada za mentorski pregled.',
                style: theme.bodyMedium,
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _isPicking ? null : _pickAndSubmit,
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(
                submissions.isEmpty ? 'Predaj rad' : 'Predaj novu verziju',
              ),
            ),
            for (final submission in submissions) ...[
              const Divider(height: 28),
              Text('Verzija ${submission.version}', style: theme.titleMedium),
              const SizedBox(height: 4),
              Text(submission.fileName, style: theme.bodyMedium),
              const SizedBox(height: 4),
              Text(submission.status.label, style: theme.bodySmall),
              Text(
                'Predato ${_formatProjectDate(submission.submittedAt)}',
                style: theme.bodySmall,
              ),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) =>
                        ThesisDocumentScreen(submission: submission),
                  ),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Otvori PDF'),
              ),
              for (final comment in comments.where(
                (comment) => comment.submissionVersion == submission.version,
              )) ...[
                const SizedBox(height: 8),
                Text(
                  '${comment.authorName} · ${_formatProjectDate(comment.createdAt)}',
                  style: theme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(comment.text, style: theme.bodyMedium),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

String _formatProjectDate(DateTime date) => '${date.day}. ${date.month}. ${date.year}.';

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
    Navigator.of(context).pop((
      title: _titleController.text.trim(),
      dueDate: _dueDate,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final dueDate = _dueDate;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title.isEmpty ? 'Dodaj završni rad' : 'Uredi završni rad'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Naziv završnog rada'),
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

class _Metric extends StatelessWidget {//prikazuje metriku sa vrednošću i labelom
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
      child: Column(//za prikazivanje vrednosti i labela u metriki
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontFamily: 'Geist Mono', fontSize: 21)),
          const SizedBox(height: 3),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _StatusPanel extends StatelessWidget {//prikazuje status rada sa informacijama o planu i roku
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
          Text('Status rada', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SatisPalette.ink)),
          const SizedBox(height: 5),
          Text('U planu', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 20)),
          const SizedBox(height: 4),
          Text('Rok 14. decembar · bez kašnjenja', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SatisPalette.ink)),
        ],
      ),
    );
  }
}

class _NextStepPanel extends StatelessWidget { //prikazuje sledeći korak sa informacijama o obavezama i linkom za otvaranje poglavlja
  const _NextStepPanel({required this.onTap});

  final VoidCallback onTap;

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
              Text('Sledeći korak', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SatisPalette.ink)),
              const SizedBox(height: 5),
              Text('3 obavezne izmene u poglavlju Rezultati', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              Text('Otvori poglavlje  →', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChapterRow extends StatelessWidget {//prikazuje red sa informacijama o poglavlju, uključujući naziv, napredak i status zatvorenosti
  const _ChapterRow({required this.name, required this.progress, this.closed = false});

  final String name;
  final String progress;
  final bool closed;

  @override
  Widget build(BuildContext context) {
    final background = closed ? SatisPalette.closedBackground : SatisPalette.surface;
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
          Expanded(child: Text(name, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: foreground))),
          Text(progress, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: foreground)),
        ],
      ),
    );
  }
}
