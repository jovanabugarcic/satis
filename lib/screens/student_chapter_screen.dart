import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';
import '../models/student_work.dart';
import '../models/thesis_submission.dart';
import '../services/demo_auth_service.dart';
import '../services/demo_workspace.dart';
import '../services/thesis_document_picker.dart';
import 'chapter_review_widgets.dart';
import 'thesis_document_screen.dart';

int? daysUntilThesisDeadline(DateTime? dueDate) {
  if (dueDate == null) return null;
  DateTime calendarDay(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);
  return calendarDay(dueDate).difference(calendarDay(DateTime.now())).inDays;
}

class StudentChapterScreen extends StatelessWidget {
  const StudentChapterScreen({
    required this.work,
    required this.chapter,
    required this.student,
    required this.workspace,
    required this.pickDocument,
    super.key,
  });

  final StudentWork work;
  final ThesisChapter chapter;
  final DemoUser student;
  final DemoWorkspace workspace;
  final ThesisDocumentPicker pickDocument;

  void _openNext(BuildContext context, ThesisChapter next) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => StudentChapterScreen(
          work: work,
          chapter: next,
          student: student,
          workspace: workspace,
          pickDocument: pickDocument,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(chapter.title)),
      body: ListenableBuilder(
        listenable: work,
        builder: (context, _) {
          final chapters = work.chapters;
          final remaining = chapters.where((item) => !item.isClosed).toList();
          final canStart = remaining
              .where((item) => !item.isExhausted)
              .toList();
          final next = canStart.isEmpty
              ? null
              : canStart.firstWhere(
                  (item) => item.id > chapter.id,
                  orElse: () => canStart.first,
                );
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              if (chapter.isClosed)
                _ChapterClosure(
                  work: work,
                  chapter: chapter,
                  remaining: remaining.length,
                  nextTitle: next?.title,
                  onContinue: next == null
                      ? () => Navigator.of(context).pop()
                      : () => _openNext(context, next),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                  child: Text(
                    'Poglavlje ${chapters.indexOf(chapter) + 1} od ${chapters.length}',
                  ),
                ),
              StudentSubmissionPanel(
                work: work,
                chapter: chapter,
                student: student,
                workspace: workspace,
                pickDocument: pickDocument,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChapterClosure extends StatelessWidget {
  const _ChapterClosure({
    required this.work,
    required this.chapter,
    required this.remaining,
    this.nextTitle,
    required this.onContinue,
  });

  final StudentWork work;
  final ThesisChapter chapter;
  final int remaining;
  final String? nextTitle;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final version = chapter.latest!;
    final criteria = chapter.criteria.length;
    final corrected = <String>{
      for (final submission in chapter.submissions)
        ...submission.correctionNotes.keys,
    }.length;
    final kept = work.comments
        .where(
          (comment) =>
              comment.chapterId == chapter.id &&
              work.suggestionResponseFor(comment) == SuggestionResponse.kept,
        )
        .length;
    final days = daysUntilThesisDeadline(work.dueDate);

    return Card(
      color: SatisPalette.closedBackground,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: SatisPalette.closedText,
            ),
            const SizedBox(height: 10),
            Text('Poglavlje je zatvoreno', style: theme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              '${chapter.fulfilledCriteria}/$criteria kriterijuma ispunjeno',
              style: theme.titleMedium,
            ),
            Text(
              'Zatvoreno u krugu ${version.version} od ${ThesisChapter.maxVersions}.',
            ),
            if (corrected > 0) Text('Odobrene obavezne izmene · $corrected'),
            if (kept > 0) Text('Zadržane formulacije po tvom izboru · $kept'),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onContinue,
              icon: Icon(
                nextTitle == null
                    ? Icons.dashboard_outlined
                    : Icons.arrow_forward,
              ),
              label: Text(
                nextTitle == null
                    ? 'Vrati se na pregled'
                    : 'Sledeće poglavlje · $nextTitle',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              [
                'Nezatvorena poglavlja · $remaining',
                if (days != null && days >= 0) 'Dana do roka · $days',
                if (days != null && days < 0) 'Dana od isteka roka · ${-days}',
              ].join(' | '),
              style: theme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class StudentSubmissionPanel extends StatefulWidget {
  const StudentSubmissionPanel({
    required this.work,
    required this.chapter,
    required this.student,
    required this.workspace,
    required this.pickDocument,
    super.key,
  });

  final StudentWork work;
  final ThesisChapter chapter;
  final DemoUser student;
  final DemoWorkspace workspace;
  final ThesisDocumentPicker pickDocument;

  @override
  State<StudentSubmissionPanel> createState() => _StudentSubmissionPanelState();
}

class _StudentSubmissionPanelState extends State<StudentSubmissionPanel> {
  bool _isPicking = false;

  Future<void> _pickAndSubmit() async {
    if (_isPicking || widget.chapter.submissionBlock != null) return;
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

      final submitted = widget.workspace.submitThesis(
        widget.student,
        chapterId: widget.chapter.id,
        fileName: document.fileName,
        pdfBytes: document.pdfBytes,
      );
      _showMessage(
        submitted
            ? 'Rad je predat na pregled.'
            : widget.chapter.submissionBlock ??
                  'Predaja nije uspela. Proveri PDF i pokušaj ponovo.',
      );
    } on FormatException catch (error) {
      if (mounted) _showMessage(error.message);
    } on Exception {
      if (mounted) _showMessage('PDF nije moguće učitati. Pokušaj ponovo.');
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _versionCard(BuildContext context, ThesisSubmission submission) {
    final theme = Theme.of(context).textTheme;
    final chapter = widget.chapter;
    final date = submission.submittedAt;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Verzija ${submission.version}', style: theme.titleMedium),
          Text(submission.fileName, style: theme.bodyMedium),
          Text(submission.status.label, style: theme.bodySmall),
          ThesisVersionFeedback(
            work: widget.work,
            chapter: chapter,
            submission: submission,
            onMarkCorrection: (criterion, done) {
              final saved = widget.workspace.markCorrection(
                widget.student,
                chapterId: chapter.id,
                version: submission.version,
                criterion: criterion,
                done: done,
              );
              if (!saved) _showMessage('Oznaka izmene nije sačuvana.');
            },
            onRespondToSuggestion: (comment, response) {
              if (!widget.workspace.respondToSuggestion(
                widget.student,
                comment,
                response,
              )) {
                _showMessage('Odgovor nije sačuvan.');
              }
            },
          ),
          Text(
            'Predato ${date.day}. ${date.month}. ${date.year}.',
            style: theme.bodySmall,
          ),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ThesisDocumentScreen(submission: submission),
              ),
            ),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Otvori PDF'),
          ),
        ],
      ),
    );
  }

  Widget _uploadButton(ThesisChapter chapter, bool wholeThesis) {
    final block = chapter.submissionBlock;
    if (block != null) return Text(block);

    return FilledButton.icon(
      onPressed: _isPicking ? null : _pickAndSubmit,
      icon: const Icon(Icons.upload_file_outlined),
      label: Text(
        chapter.versionCount > 0
            ? 'Predaj novu verziju'
            : wholeThesis
            ? 'Predaj rad'
            : 'Predaj poglavlje',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final chapter = widget.chapter;
    final latest = chapter.latest;
    final wholeThesis = chapter.id == 0;
    final closedChapter = !wholeThesis && chapter.isClosed;
    final history = closedChapter
        ? chapter.submissions
        : chapter.submissions.skip(1);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!closedChapter) ...[
              Text(
                wholeThesis ? 'Predaja celog rada' : chapter.roundLabel,
                style: theme.titleMedium,
              ),
              if (wholeThesis)
                Text(
                  'Iskorišćene predaje ${chapter.versionCount}/${ThesisChapter.maxVersions}',
                  style: theme.bodySmall,
                ),
              const SizedBox(height: 8),
              if (chapter.canEditCriteria)
                CriteriaAgreementPanel(
                  chapter: chapter,
                  participant: ThesisParticipant.student,
                  onPropose: (titles) => widget.workspace.proposeCriteria(
                    widget.student,
                    widget.student,
                    chapter.id,
                    titles,
                  ),
                  onConfirm: (criteria) => widget.workspace.confirmCriteria(
                    widget.student,
                    widget.student,
                    chapter.id,
                    criteria,
                  ),
                ),
              if (wholeThesis) _uploadButton(chapter, wholeThesis),
              if (latest != null) ...[
                const Divider(height: 20),
                _versionCard(context, latest),
              ],
              if (!wholeThesis) _uploadButton(chapter, wholeThesis),
              if (latest != null && chapter.criteriaConfirmed)
                ExpansionTile(
                  title: const Text('Dogovoreni kriterijumi'),
                  tilePadding: EdgeInsets.zero,
                  children: [
                    for (final criterion in chapter.criteria)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.checklist_outlined),
                        title: Text(criterion),
                      ),
                  ],
                ),
            ],
            if (history.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(top: 4),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                title: Text(
                  chapter.isClosed ? 'Arhiva verzija' : 'Ranije verzije',
                ),
                children: [
                  for (final submission in history)
                    _versionCard(context, submission),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
