import 'package:flutter/material.dart';

import '../../core/theme/satis_palette.dart';
import '../../models/student_work.dart';
import '../../models/thesis_submission.dart';
import '../../services/demo_auth_service.dart';
import '../../services/demo_workspace.dart';
import '../../services/thesis_document_picker.dart';
import '../../widgets/chapter_review_widgets.dart';
import '../shared/thesis_document_screen.dart';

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
    this.focusedVersion,
    super.key,
  });

  final StudentWork work;
  final ThesisChapter chapter;
  final DemoUser student;
  final DemoWorkspace workspace;
  final ThesisDocumentPicker pickDocument;
  final int? focusedVersion;

  void _replaceWithChapter(BuildContext context, ThesisChapter next) {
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
      appBar: AppBar(
        title: Text(chapter.title),
        actions: [
          if (focusedVersion != null)
            IconButton(
              onPressed: () => _replaceWithChapter(context, chapter),
              icon: const Icon(Icons.article_outlined),
              tooltip: chapter.id == 0
                  ? 'Otvori predaju rada'
                  : 'Otvori poglavlje',
            ),
        ],
      ),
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
              if (focusedVersion == null && chapter.id != 0 && chapter.isClosed)
                _ChapterClosure(
                  key: ValueKey((chapter.id, chapter.latest!.version)),
                  work: work,
                  chapter: chapter,
                  remaining: remaining.length,
                  nextTitle: next?.title,
                  onContinue: next == null
                      ? () => Navigator.of(context).pop()
                      : () => _replaceWithChapter(context, next),
                ),
              StudentSubmissionPanel(
                work: work,
                chapter: chapter,
                student: student,
                workspace: workspace,
                pickDocument: pickDocument,
                focusedVersion: focusedVersion,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChapterClosure extends StatefulWidget {
  const _ChapterClosure({
    super.key,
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
  State<_ChapterClosure> createState() => _ChapterClosureState();
}

class _ChapterClosureState extends State<_ChapterClosure> {
  late final _firstOpening = widget.work.markChapterApprovalSeen(
    widget.chapter.id,
    widget.chapter.latest!.version,
  );

  @override
  Widget build(BuildContext context) {
    final chapter = widget.chapter;
    final work = widget.work;
    final nextTitle = widget.nextTitle;
    final remaining = widget.remaining;
    final animate = _firstOpening && !MediaQuery.disableAnimationsOf(context);
    final duration = animate
        ? const Duration(milliseconds: 650)
        : Duration.zero;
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
    final mentorNotes = work
        .commentsFor(chapter.id, version.version)
        .where(
          (comment) =>
              comment.isReviewSummary && comment.text != version.status.label,
        );

    return TweenAnimationBuilder<Color?>(
      key: const ValueKey('chapter-approval-celebration'),
      tween: ColorTween(
        begin: animate
            ? Color.lerp(SatisPalette.closedBackground, SatisPalette.sage, 0.38)
            : SatisPalette.closedBackground,
        end: SatisPalette.closedBackground,
      ),
      duration: duration,
      curve: Curves.easeOut,
      builder: (context, color, child) => Card(
        color: color,
        margin: const EdgeInsets.only(bottom: 12),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: animate ? 0.82 : 1.0, end: 1.0),
              duration: duration,
              curve: Curves.easeOut,
              builder: (_, scale, icon) =>
                  Transform.scale(scale: scale, child: icon),
              child: const Icon(
                Icons.check_circle_outline,
                color: SatisPalette.closedText,
                size: 34,
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              header: true,
              child: Text('Poglavlje je odobreno', style: theme.headlineSmall),
            ),
            const SizedBox(height: 6),
            Text(
              '${chapter.fulfilledCriteria}/$criteria kriterijuma ispunjeno',
              style: theme.titleMedium,
            ),
            Text('Odobrena je verzija ${version.version}.'),
            if (mentorNotes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Poruka mentora', style: theme.titleSmall),
              Text(mentorNotes.first.text),
            ],
            TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ThesisDocumentScreen(
                    submission: version,
                    work: work,
                    chapterId: chapter.id,
                  ),
                ),
              ),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Otvori odobreni PDF'),
            ),
            if (corrected > 0) Text('Odobrene obavezne izmene · $corrected'),
            if (kept > 0) Text('Zadržane formulacije po tvom izboru · $kept'),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: widget.onContinue,
              icon: Icon(
                nextTitle == null
                    ? Icons.dashboard_outlined
                    : Icons.arrow_forward,
              ),
              label: Text(
                nextTitle == null ? 'Nazad' : 'Sledeće poglavlje · $nextTitle',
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
    this.focusedVersion,
    super.key,
  });

  final StudentWork work;
  final ThesisChapter chapter;
  final DemoUser student;
  final DemoWorkspace workspace;
  final ThesisDocumentPicker pickDocument;
  final int? focusedVersion;

  @override
  State<StudentSubmissionPanel> createState() => _StudentSubmissionPanelState();
}

class _StudentSubmissionPanelState extends State<StudentSubmissionPanel> {
  bool _isPicking = false;

  Future<void> _pickAndSubmit() async {
    final chapter = widget.chapter;
    if (_isPicking || chapter.id == 0 || chapter.submissionBlock != null) {
      return;
    }
    setState(() => _isPicking = true);

    try {
      final document = await widget.pickDocument();
      if (document == null || !mounted) return;
      if (chapter.submissionBlockFor(document.pdfBytes) case final reason?) {
        _showMessage(reason);
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Potvrdi predaju'),
          content: Text(
            'Pošalji „${document.fileName}“ mentoru kao verziju ${chapter.versionCount + 1} za „${chapter.title}“.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Otkaži'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Pošalji'),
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
            ? 'PDF je poslat mentoru.'
            : chapter.submissionBlockFor(document.pdfBytes) ??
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

  void _openPdf(ThesisSubmission submission, {MentorComment? comment}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ThesisDocumentScreen(
          submission: submission,
          work: widget.work,
          chapterId: widget.chapter.id,
          focusedComment: comment,
        ),
      ),
    );
  }

  Widget _versionCard(
    BuildContext context,
    ThesisSubmission submission, {
    bool showCriteria = true,
  }) {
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
            showCriteria: showCriteria,
            onOpenPdfComment: (comment) =>
                _openPdf(submission, comment: comment),
            onRespondToSuggestion: showCriteria
                ? null
                : (comment, response) {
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
            onPressed: () => _openPdf(submission),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Otvori PDF'),
          ),
        ],
      ),
    );
  }

  void _markTask(CriterionTask task, bool done) {
    final saved = widget.workspace.markCorrection(
      widget.student,
      chapterId: task.chapter.id,
      version: task.version!,
      criterion: task.criterion,
      done: done,
    );
    if (!saved) _showMessage('Oznaka izmene nije sačuvana.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final chapter = widget.chapter;
    final version = widget.focusedVersion;
    final latest = chapter.latest;

    final history = chapter.isClosed || chapter.id == 0
        ? chapter.submissions
        : chapter.submissions.skip(1);
    final block = chapter.submissionBlock;
    final currentResults = latest?.criterionResults ?? const <String, bool>{};
    final confirmed = currentResults.values.where((isMet) => isMet).length;
    final previous = latest == null
        ? null
        : chapter.submissionForVersion(latest.version - 1);
    final newlyConfirmed = currentResults.entries
        .where(
          (result) =>
              result.value && previous?.criterionResults[result.key] != true,
        )
        .length;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (version != null) ...[
              if (chapter.submissionForVersion(version) case final submitted?)
                _versionCard(context, submitted)
              else
                const Text('Ova verzija više nije dostupna.'),
            ] else ...[
              if (!chapter.isClosed && chapter.id != 0) ...[
                Text(chapter.progressLabel, style: theme.titleMedium),
                if (latest != null)
                  Text(chapter.roundLabel, style: theme.bodySmall),
                const SizedBox(height: 8),
                if (block == null)
                  FilledButton.icon(
                    onPressed: _isPicking ? null : _pickAndSubmit,
                    icon: const Icon(Icons.upload_file_outlined),
                    label: const Text('Pošalji PDF mentoru'),
                  )
                else
                  Text(block),
                if (latest case final review?
                    when review.status ==
                            ThesisSubmissionStatus.changesRequested &&
                        review.correctionNotes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Izmene možeš da označiš kao urađene nakon slanja nove PDF verzije.',
                      style: theme.bodySmall,
                    ),
                  ),
                const SizedBox(height: 12),
                if (chapter.hasCriteria) ...[
                  Text('Kriterijumi za završetak', style: theme.titleSmall),
                  const SizedBox(height: 6),
                  if (confirmed > 0) ...[
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      tileColor: SatisPalette.closedBackground,
                      leading: const Icon(
                        Icons.check_circle_outline,
                        color: SatisPalette.closedText,
                      ),
                      title: Text(
                        'Mentor je potvrdio $confirmed od ${chapter.criteria.length} kriterijuma.',
                      ),
                      subtitle: newlyConfirmed > 0
                          ? Text('Novi potvrđeni kriterijumi · $newlyConfirmed')
                          : null,
                    ),
                    const SizedBox(height: 8),
                  ],
                  for (final task in chapter.criterionTasks)
                    CriterionTaskTile(
                      task: task,
                      onMark: task.canMark
                          ? (done) => _markTask(task, done)
                          : null,
                    ),
                ],
                if (latest != null)
                  ExpansionTile(
                    title: const Text('Komentari i PDF'),
                    subtitle: Text(latest.fileName),
                    tilePadding: EdgeInsets.zero,
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _versionCard(context, latest, showCriteria: false),
                    ],
                  ),
              ],
              if (history.isNotEmpty)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  title: const Text('Arhiva verzija'),
                  children: [
                    for (final submission in history)
                      _versionCard(context, submission),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}
