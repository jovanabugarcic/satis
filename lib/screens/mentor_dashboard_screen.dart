import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';
import '../models/student_work.dart';
import '../models/thesis_submission.dart';
import '../services/demo_auth_service.dart';
import '../services/demo_workspace.dart';
import 'chapter_review_widgets.dart';
import 'thesis_document_screen.dart';

class MentorDashboardScreen extends StatelessWidget {
  const MentorDashboardScreen({
    required this.mentor,
    required this.auth,
    required this.workspace,
    required this.onSignOut,
    super.key,
  });

  final DemoUser mentor;
  final DemoAuthService auth;
  final DemoWorkspace workspace;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final students = auth.assignedStudents(mentor);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mentorski pregled'),
        actions: [
          IconButton(
            onPressed: onSignOut,
            icon: const Icon(Icons.logout),
            tooltip: 'Odjavi se',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Text(mentor.name, style: textTheme.bodyMedium),
          const SizedBox(height: 16),
          Text('Dodeljeni studenti', style: textTheme.headlineSmall),
          const SizedBox(height: 12),
          if (students.isEmpty)
            const Text('Trenutno nema dodeljenih studenata.'),
          for (final student in students)
            Card(
              elevation: 0,
              color: SatisPalette.surface,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.school_outlined),
                title: Text(student.name),
                subtitle: _StudentQueueSummary(
                  student: student,
                  work: workspace.assignedWork(mentor, student),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _MentorStudentScreen(
                      mentor: mentor,
                      student: student,
                      workspace: workspace,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

({int reviews, int agreements}) _pendingWork(StudentWork work) {
  final chapters = [...work.chapters, work.wholeThesis];
  return (
    reviews: chapters
        .where(
          (chapter) => chapter.latest?.status == ThesisSubmissionStatus.pending,
        )
        .length,
    agreements: chapters
        .where(
          (chapter) => chapter.awaitsConfirmationFrom(ThesisParticipant.mentor),
        )
        .length,
  );
}

class _StudentQueueSummary extends StatelessWidget {
  const _StudentQueueSummary({required this.student, required this.work});

  final DemoUser student;
  final StudentWork? work;

  @override
  Widget build(BuildContext context) {
    final work = this.work;
    if (work == null) return Text(student.email);
    return ListenableBuilder(
      listenable: work,
      builder: (context, _) {
        final queue = _pendingWork(work);
        return Text(
          [
            student.email,
            if (queue.reviews > 0) 'Čeka pregled · ${queue.reviews}',
            if (queue.agreements > 0)
              'Čeka potvrdu kriterijuma · ${queue.agreements}',
          ].join('\n'),
        );
      },
    );
  }
}

class _MentorStudentScreen extends StatefulWidget {
  const _MentorStudentScreen({
    required this.mentor,
    required this.student,
    required this.workspace,
  });

  final DemoUser mentor;
  final DemoUser student;
  final DemoWorkspace workspace;

  @override
  State<_MentorStudentScreen> createState() => _MentorStudentScreenState();
}

class _MentorStudentScreenState extends State<_MentorStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submitComment() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (!widget.workspace.addMentorComment(
      widget.mentor,
      widget.student,
      _commentController.text.trim(),
    )) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Komentar nije sačuvan.')));
      return;
    }

    _commentController.clear();
    FocusScope.of(context).unfocus();
  }

  void _openSubmission(ThesisSubmission submission) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ThesisDocumentScreen(submission: submission),
      ),
    );
  }

  Future<void> _reviewSubmission(
    StudentWork work,
    ThesisChapter chapter,
    ThesisSubmission submission,
  ) async {
    final previous = chapter.submissions.skip(1);
    final review = await showDialog<_ThesisReview>(
      context: context,
      builder: (_) => _ThesisReviewDialog(
        version: submission.version,
        criteria: chapter.criteria,
        previousFeedback: previous.isEmpty
            ? null
            : ThesisVersionFeedback(
                work: work,
                chapter: chapter,
                submission: previous.first,
              ),
      ),
    );
    if (!mounted || review == null) return;

    final saved = widget.workspace.reviewThesis(
      widget.mentor,
      widget.student,
      chapterId: chapter.id,
      version: submission.version,
      text: review.text,
      status: review.status,
      criterionResults: review.results,
      correctionNotes: review.notes,
      category: review.category,
      optionalFeedback: review.optionalFeedback,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(saved ? 'Pregled je sačuvan.' : 'Pregled nije sačuvan.'),
      ),
    );
  }

  Widget _chapterPanel(StudentWork work, ThesisChapter chapter) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(chapter.roundLabel),
        const SizedBox(height: 8),
        CriteriaAgreementPanel(
          chapter: chapter,
          participant: ThesisParticipant.mentor,
          onPropose: (titles) => widget.workspace.proposeCriteria(
            widget.mentor,
            widget.student,
            chapter.id,
            titles,
          ),
          onConfirm: (criteria) => widget.workspace.confirmCriteria(
            widget.mentor,
            widget.student,
            chapter.id,
            criteria,
          ),
        ),
        if (chapter.isClosed)
          const Text('Arhiva verzija')
        else if (chapter.isExhausted)
          const Text(
            'Iskorišćene su sve tri predaje. Dogovorite naredni korak.',
          ),
        if (chapter.submissions.isEmpty)
          const Text('Student još nije predao PDF.'),
        for (final submission in chapter.submissions)
          _ThesisSubmissionCard(
            key: ValueKey(submission.version),
            submission: submission,
            feedback: ThesisVersionFeedback(
              work: work,
              chapter: chapter,
              submission: submission,
            ),
            onOpen: () => _openSubmission(submission),
            onReview: chapter.canReview(submission)
                ? () => _reviewSubmission(work, chapter, submission)
                : null,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final work = widget.workspace.assignedWork(widget.mentor, widget.student);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(widget.student.name)),
      body: work == null
          ? const Center(child: Text('Rad ovog studenta nije dostupan.'))
          : ListenableBuilder(
              listenable: work,
              builder: (context, child) {
                final obligations = work.obligations;
                final completed = obligations
                    .where((obligation) => obligation.isCompleted)
                    .length;
                final dueDate = work.dueDate;
                final queue = _pendingWork(work);
                final chapters = work.chapters;
                final comments = work.comments;
                final generalComments = comments.where(
                  (comment) => comment.submissionVersion == null,
                );

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  children: [
                    Text(
                      work.title.isEmpty ? 'Naslov rada nije unet' : work.title,
                      style: textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      dueDate == null
                          ? 'Rok predaje nije unet.'
                          : 'Rok predaje: ${_formatDate(dueDate)}',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    if (queue.reviews > 0 || queue.agreements > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Wrap(
                          spacing: 6,
                          children: [
                            if (queue.reviews > 0)
                              Chip(
                                label: Text(
                                  'Pregledi na čekanju · ${queue.reviews}',
                                ),
                              ),
                            if (queue.agreements > 0)
                              Chip(
                                label: Text(
                                  'Dogovori na čekanju · ${queue.agreements}',
                                ),
                              ),
                          ],
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    if (chapters.isNotEmpty) ...[
                      Text('Poglavlja', style: textTheme.titleMedium),
                      const SizedBox(height: 8),
                      for (final chapter in chapters)
                        ThesisChapterTile(
                          key: ValueKey(chapter.id),
                          chapter: chapter,
                          child: _chapterPanel(work, chapter),
                        ),
                      const SizedBox(height: 16),
                    ],
                    Text('Predaja celog rada', style: textTheme.titleMedium),
                    const SizedBox(height: 8),
                    _chapterPanel(work, work.wholeThesis),
                    const SizedBox(height: 24),
                    Text('Obaveze', style: textTheme.titleMedium),
                    const SizedBox(height: 6),
                    if (obligations.isEmpty)
                      const Text('Student još nema obaveze.')
                    else ...[
                      Text('$completed od ${obligations.length} završeno'),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: completed / obligations.length,
                        color: SatisPalette.closedText,
                        backgroundColor: SatisPalette.closedBackground,
                      ),
                      for (final obligation in obligations)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            obligation.isCompleted
                                ? Icons.check_circle_outline
                                : Icons.radio_button_unchecked,
                            color: obligation.isCompleted
                                ? SatisPalette.closedText
                                : SatisPalette.mutedText,
                            semanticLabel: obligation.isCompleted
                                ? 'Završena obaveza'
                                : 'Aktivna obaveza',
                          ),
                          title: Text(obligation.title),
                          subtitle: Text(
                            '${obligation.category} · Rok ${_formatDate(obligation.dueDate)}',
                          ),
                        ),
                    ],
                    const SizedBox(height: 24),
                    Text('Opšti komentari', style: textTheme.titleMedium),
                    const SizedBox(height: 10),
                    Form(
                      key: _formKey,
                      child: TextFormField(
                        controller: _commentController,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 2,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: 'Novi komentar',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: SatisPalette.surface,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Unesi komentar.'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: _submitComment,
                        icon: const Icon(Icons.send_outlined),
                        label: const Text('Pošalji komentar'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (generalComments.isEmpty)
                      const Text('Još nema opštih komentara.')
                    else
                      for (final comment in generalComments)
                        Card(
                          elevation: 0,
                          color: SatisPalette.surface,
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: _MentorCommentEntry(comment: comment),
                          ),
                        ),
                  ],
                );
              },
            ),
    );
  }
}

class _ThesisSubmissionCard extends StatelessWidget {
  const _ThesisSubmissionCard({
    required this.submission,
    required this.feedback,
    required this.onOpen,
    required this.onReview,
    super.key,
  });

  final ThesisSubmission submission;
  final Widget feedback;
  final VoidCallback onOpen;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final submittedAt = submission.submittedAt;
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(submittedAt),
      alwaysUse24HourFormat: true,
    );

    return Card(
      elevation: 0,
      color: SatisPalette.surface,
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Verzija ${submission.version}',
                  style: textTheme.titleMedium,
                ),
                Text(submission.status.label, style: textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 6),
            Text(submission.fileName, style: textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(
              'Predato ${_formatDate(submittedAt)} u $time',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Otvori PDF'),
                ),
                if (onReview != null)
                  FilledButton.tonalIcon(
                    onPressed: onReview,
                    icon: const Icon(Icons.rate_review_outlined),
                    label: const Text('Pregledaj verziju'),
                  ),
              ],
            ),
            feedback,
          ],
        ),
      ),
    );
  }
}

class _MentorCommentEntry extends StatelessWidget {
  const _MentorCommentEntry({required this.comment});

  final MentorComment comment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${comment.authorName} · ${_formatDate(comment.createdAt)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (comment.category case final category?)
          ThesisFeedbackLabel(category: category),
        const SizedBox(height: 4),
        Text(comment.text),
      ],
    );
  }
}

typedef _ThesisReview = ({
  String text,
  ThesisSubmissionStatus? status,
  Map<String, bool> results,
  Map<String, String> notes,
  ThesisFeedbackCategory category,
  List<OptionalThesisFeedback> optionalFeedback,
});

class _ThesisReviewDialog extends StatefulWidget {
  const _ThesisReviewDialog({
    required this.version,
    required this.criteria,
    this.previousFeedback,
  });

  final int version;
  final List<String> criteria;
  final Widget? previousFeedback;

  @override
  State<_ThesisReviewDialog> createState() => _ThesisReviewDialogState();
}

class _OptionalFeedbackDraft {
  _OptionalFeedbackDraft(this.category);

  final ThesisFeedbackCategory category;
  String text = '';
}

class _ThesisReviewDialogState extends State<_ThesisReviewDialog> {
  final _formKey = GlobalKey<FormState>();
  final _results = <String, bool>{};
  final _notes = <String, String>{};
  final _optionalNotes = <_OptionalFeedbackDraft>[];
  bool get _showOptionalNotes => _hasCriteria && !_lastRound && !_justComment;
  String _comment = '';
  ThesisFeedbackCategory _category = ThesisFeedbackCategory.suggestion;
  bool get _hasCriteria => widget.criteria.isNotEmpty;
  bool get _lastRound => widget.version == ThesisChapter.maxVersions;
  late ThesisSubmissionStatus _mode = _hasCriteria
      ? ThesisSubmissionStatus.approved
      : _lastRound
      ? ThesisSubmissionStatus.changesRequested
      : ThesisSubmissionStatus.pending;

  bool get _justComment => _mode == ThesisSubmissionStatus.pending;

  void _saveReview() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();
    final status = _justComment
        ? null
        : !_hasCriteria
        ? _mode
        : _results.values.every((isMet) => isMet)
        ? ThesisSubmissionStatus.approved
        : ThesisSubmissionStatus.changesRequested;
    Navigator.of(context).pop<_ThesisReview>((
      text: _comment,
      status: status,
      results: _justComment ? const {} : _results,
      notes: _justComment ? const {} : _notes,
      category: _category,
      optionalFeedback: _showOptionalNotes
          ? [
              for (final note in _optionalNotes)
                (category: note.category, text: note.text),
            ]
          : const [],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return AlertDialog(
      scrollable: true,
      title: Text('Pregled verzije ${widget.version}'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.previousFeedback case final feedback?)
                ExpansionTile(
                  title: const Text('Izmene i odgovori iz prethodne verzije'),
                  tilePadding: EdgeInsets.zero,
                  children: [feedback],
                ),
              if (_lastRound) ...[
                Text(
                  'Poslednji krug. Zabeleži ishod i obavezne izmene.',
                  style: theme.bodySmall,
                ),
                const SizedBox(height: 8),
              ],
              if (!_lastRound || !_hasCriteria)
                DropdownButtonFormField<ThesisSubmissionStatus>(
                  decoration: const InputDecoration(
                    labelText: 'Ishod pregleda',
                  ),
                  initialValue: _mode,
                  isExpanded: true,
                  items: [
                    if (!_lastRound)
                      const DropdownMenuItem(
                        value: ThesisSubmissionStatus.pending,
                        child: Text('Samo komentar'),
                      ),
                    if (!_hasCriteria)
                      const DropdownMenuItem(
                        value: ThesisSubmissionStatus.changesRequested,
                        child: Text('Zatraži izmene'),
                      ),
                    DropdownMenuItem(
                      value: ThesisSubmissionStatus.approved,
                      child: Text(
                        _hasCriteria ? 'Proveri kriterijume' : 'Odobri rad',
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _mode = value);
                  },
                ),
              if (_justComment)
                DropdownButtonFormField<ThesisFeedbackCategory>(
                  decoration: const InputDecoration(
                    labelText: 'Vrsta komentara',
                  ),
                  initialValue: _category,
                  items: const [
                    DropdownMenuItem(
                      value: ThesisFeedbackCategory.suggestion,
                      child: Text('Predlog'),
                    ),
                    DropdownMenuItem(
                      value: ThesisFeedbackCategory.style,
                      child: Text('Stil'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) _category = value;
                  },
                )
              else
                for (final criterion in widget.criteria) ...[
                  const SizedBox(height: 14),
                  Text(criterion, style: theme.titleSmall),
                  DropdownButtonFormField<bool>(
                    initialValue: _results[criterion],
                    decoration: const InputDecoration(
                      labelText: 'Status kriterijuma',
                    ),
                    items: const [
                      DropdownMenuItem(value: true, child: Text('Ispunjen')),
                      DropdownMenuItem(
                        value: false,
                        child: Text('Potrebna izmena'),
                      ),
                    ],
                    validator: (value) =>
                        value == null ? 'Izaberi status.' : null,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _results[criterion] = value;
                        if (value) _notes.remove(criterion);
                      });
                    },
                  ),
                  if (_results[criterion] == false)
                    TextFormField(
                      initialValue: _notes[criterion],
                      decoration: const InputDecoration(
                        labelText: 'Obavezna izmena',
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: 3,
                      minLines: 1,
                      onChanged: (value) => _notes[criterion] = value,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Opiši potrebnu izmenu.'
                          : null,
                    ),
                ],
              if (_showOptionalNotes) ...[
                const SizedBox(height: 8),
                for (final note in _optionalNotes)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: TextFormField(
                      key: ObjectKey(note),
                      initialValue: note.text,
                      decoration: InputDecoration(
                        labelText: note.category.label,
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _optionalNotes.remove(note)),
                          tooltip: 'Ukloni napomenu',
                          icon: const Icon(Icons.close),
                        ),
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 1,
                      maxLines: 3,
                      onChanged: (value) => note.text = value,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Unesi tekst napomene.'
                          : null,
                    ),
                  ),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => setState(
                        () => _optionalNotes.add(
                          _OptionalFeedbackDraft(
                            ThesisFeedbackCategory.suggestion,
                          ),
                        ),
                      ),
                      child: const Text('Dodaj predlog'),
                    ),
                    TextButton(
                      onPressed: () => setState(
                        () => _optionalNotes.add(
                          _OptionalFeedbackDraft(ThesisFeedbackCategory.style),
                        ),
                      ),
                      child: const Text('Dodaj napomenu o stilu'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                decoration: InputDecoration(
                  labelText: !_justComment && _hasCriteria
                      ? 'Sažetak pregleda (opciono)'
                      : 'Komentar uz verziju',
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 5,
                validator: (value) =>
                    (_justComment || !_hasCriteria) &&
                        (value == null || value.trim().isEmpty)
                    ? 'Unesi komentar.'
                    : null,
                onSaved: (value) => _comment = value?.trim() ?? '',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Otkaži'),
        ),
        FilledButton(
          onPressed: _saveReview,
          child: const Text('Sačuvaj pregled'),
        ),
      ],
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day}. ${date.month}. ${date.year}.';
