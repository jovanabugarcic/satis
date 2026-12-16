import 'package:flutter/material.dart';

import '../../core/theme/satis_palette.dart';
import '../../models/student_work.dart';
import '../../models/thesis_submission.dart';
import '../../services/demo_auth_service.dart';
import '../../services/demo_workspace.dart';
import '../../widgets/chapter_review_widgets.dart';
import '../shared/thesis_document_screen.dart';

class MentorReviewScreen extends StatefulWidget {
  const MentorReviewScreen({
    required this.work,
    required this.chapter,
    required this.version,
    required this.mentor,
    required this.student,
    required this.workspace,
    super.key,
  });

  final StudentWork work;
  final ThesisChapter chapter;
  final int version;
  final DemoUser mentor;
  final DemoUser student;
  final DemoWorkspace workspace;

  @override
  State<MentorReviewScreen> createState() => _MentorReviewScreenState();
}

class _FeedbackDraft {
  _FeedbackDraft(this.category);

  final ThesisFeedbackCategory category;
  String text = '';
}

class _MentorReviewScreenState extends State<MentorReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _results = <String, bool>{};
  final _notes = <String, String>{};
  final _optionalNotes = <_FeedbackDraft>[];
  String _summary = '';
  String? _message;

  void _showMessage(String message) => setState(() => _message = message);

  void _clearMessage() {
    if (_message != null) setState(() => _message = null);
  }

  void _saveDecision(ThesisSubmissionStatus status) {
    if (!(_formKey.currentState?.validate() ?? false)) {
      _showMessage('Proveri ocene i obavezne napomene pre slanja.');
      return;
    }
    final criteria = widget.chapter.criteria;
    if (criteria.isNotEmpty) {
      final allMet = criteria.every((criterion) => _results[criterion] == true);
      if (status == ThesisSubmissionStatus.approved && !allMet) {
        _showMessage(
          'Za odobrenje je potrebno da svi kriterijumi budu ispunjeni.',
        );
        return;
      }
      if (status == ThesisSubmissionStatus.changesRequested && allMet) {
        _showMessage('Označi bar jedan kriterijum koji zahteva izmenu.');
        return;
      }
    }

    final saved = widget.workspace.reviewThesis(
      widget.mentor,
      widget.student,
      chapterId: widget.chapter.id,
      version: widget.version,
      text: _summary,
      status: status,
      criterionResults: _results,
      correctionNotes: {
        for (final criterion in criteria)
          if (_results[criterion] == false) criterion: _notes[criterion] ?? '',
      },
      optionalFeedback: [
        for (final note in _optionalNotes)
          (category: note.category, text: note.text),
      ],
    );
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      _showMessage('Pregled nije sačuvan. Proveri status predaje.');
    }
  }

  void _sendOptionalComment(_FeedbackDraft note) {
    if (note.text.trim().isEmpty) {
      _showMessage('Unesi tekst napomene.');
      return;
    }
    final saved = widget.workspace.reviewThesis(
      widget.mentor,
      widget.student,
      chapterId: widget.chapter.id,
      version: widget.version,
      text: note.text,
      category: note.category,
    );
    if (saved) setState(() => _optionalNotes.remove(note));
    _showMessage(saved ? 'Napomena je poslata.' : 'Napomena nije poslata.');
  }

  void _openPdfComments(ThesisSubmission submission, {MentorComment? comment}) {
    final canAdd = widget.chapter.canReview(submission);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ThesisDocumentScreen(
          submission: submission,
          work: widget.work,
          chapterId: widget.chapter.id,
          focusedComment: comment,
          onAddPdfComment: canAdd
              ? (anchor, text) => widget.workspace.addPdfComment(
                  widget.mentor,
                  widget.student,
                  chapterId: widget.chapter.id,
                  version: submission.version,
                  anchor: anchor,
                  text: text,
                )
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      appBar: AppBar(title: Text('Pregled verzije ${widget.version}')),
      body: ListenableBuilder(
        listenable: widget.work,
        builder: (context, _) {
          final chapter = widget.chapter;
          final submission = chapter.submissionForVersion(widget.version);
          if (submission == null) {
            return const Center(child: Text('Ova verzija više nije dostupna.'));
          }
          final canReview = chapter.canReview(submission);
          return LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 880;
              final showPdf = wide || !keyboardOpen;
              return Flex(
                direction: wide ? Axis.horizontal : Axis.vertical,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Visibility(
                    visible: showPdf,
                    maintainState: true,
                    child: SizedBox(
                      width: wide ? constraints.maxWidth * 0.55 : null,
                      height: wide ? null : constraints.maxHeight * 0.42,
                      child: ColoredBox(
                        color: SatisPalette.surface,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      submission.fileName,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () =>
                                        _openPdfComments(submission),
                                    icon: Icon(
                                      canReview
                                          ? Icons.add_comment_outlined
                                          : Icons.mode_comment_outlined,
                                    ),
                                    label: Text(
                                      canReview
                                          ? 'Dodaj komentar u PDF-u'
                                          : 'Komentari u PDF-u',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: ThesisPdfPreview(
                                key: ObjectKey(submission.pdfBytes),
                                submission: submission,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (showPdf)
                    SizedBox(
                      width: wide ? 1 : null,
                      height: wide ? null : 1,
                      child: const ColoredBox(color: SatisPalette.line),
                    )
                  else
                    const SizedBox.shrink(),
                  Expanded(
                    child: _reviewPanel(
                      submission,
                      canReview: canReview,
                      pinActions: constraints.maxHeight >= 410,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _reviewPanel(
    ThesisSubmission submission, {
    required bool canReview,
    required bool pinActions,
  }) {
    final theme = Theme.of(context).textTheme;
    final chapter = widget.chapter;
    final criteria = chapter.criteria;
    final hasCriteria = criteria.isNotEmpty;
    final previous = chapter.submissionForVersion(submission.version - 1);
    final previousHasSuggestions =
        previous != null &&
        widget.work
            .commentsFor(chapter.id, previous.version)
            .any(
              (comment) =>
                  !comment.isReviewSummary &&
                  (comment.category == ThesisFeedbackCategory.suggestion ||
                      comment.category == ThesisFeedbackCategory.style),
            );
    final actions = canReview ? _decisionActions() : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(chapter.title, style: theme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  '${widget.student.name} · ${submission.status.label}',
                  style: theme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (canReview)
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (hasCriteria) ...[
                          Text(
                            'Kriterijumi za odobrenje',
                            style: theme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          for (final criterion in criteria)
                            _criterionCard(criterion, previous),
                        ],
                        if (submission.version ==
                            ThesisChapter.maxVersions) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Ovo je poslednja predaja. Ako su potrebne izmene, dogovorite naredni korak.',
                            style: theme.bodySmall,
                          ),
                        ] else
                          _optionalFeedback(submission),
                        if (previous != null && previousHasSuggestions)
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: const Text('Predlozi iz prethodne verzije'),
                            children: [
                              ThesisVersionFeedback(
                                work: widget.work,
                                chapter: chapter,
                                submission: previous,
                                showCriteria: false,
                              ),
                            ],
                          ),
                        const SizedBox(height: 8),
                        TextFormField(
                          decoration: InputDecoration(
                            labelText: hasCriteria
                                ? 'Sažetak pregleda (opciono)'
                                : 'Komentar uz verziju',
                            border: const OutlineInputBorder(),
                          ),
                          textCapitalization: TextCapitalization.sentences,
                          minLines: 1,
                          maxLines: 4,
                          onChanged: (value) {
                            _summary = value.trim();
                            _clearMessage();
                          },
                          validator: (value) => !hasCriteria && _summary.isEmpty
                              ? 'Unesi komentar.'
                              : null,
                        ),
                      ],
                    ),
                  )
                else
                  ThesisVersionFeedback(
                    work: widget.work,
                    chapter: chapter,
                    submission: submission,
                    onOpenPdfComment: (comment) =>
                        _openPdfComments(submission, comment: comment),
                  ),
                if (!pinActions && actions != null) actions,
              ],
            ),
          ),
        ),
        if (pinActions && actions != null) actions,
      ],
    );
  }

  Widget _criterionCard(String criterion, ThesisSubmission? previous) {
    final theme = Theme.of(context).textTheme;
    final previousNote = previous?.correctionNotes[criterion];
    final reportedDone =
        previous != null &&
        widget.chapter.isCorrectionDone(previous.version, criterion);
    return Card(
      key: ValueKey(criterion),
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(criterion, style: theme.titleSmall),
            if (previousNote != null) ...[
              const SizedBox(height: 6),
              Text(
                'Prethodna tražena izmena · verzija ${previous!.version}',
                style: theme.bodySmall,
              ),
              Text(previousNote),
              Text(
                reportedDone
                    ? 'Student je označio kao urađeno'
                    : 'Student još nije označio kao urađeno',
                style: theme.bodySmall?.copyWith(
                  color: reportedDone
                      ? SatisPalette.closedText
                      : SatisPalette.mutedText,
                ),
              ),
            ],
            FormField<bool>(
              initialValue: _results[criterion],
              validator: (value) => value == null ? 'Izaberi status.' : null,
              builder: (field) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final result in [true, false])
                          ChoiceChip(
                            label: Text(
                              result ? 'Ispunjen' : 'Potrebna izmena',
                            ),
                            selected: field.value == result,
                            onSelected: (_) {
                              field.didChange(result);
                              setState(() {
                                _results[criterion] = result;
                                _message = null;
                              });
                            },
                          ),
                      ],
                    ),
                    if (field.errorText case final error?)
                      Text(
                        error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                  ],
                );
              },
            ),
            if (_results[criterion] == false) ...[
              const SizedBox(height: 6),
              TextFormField(
                initialValue: _notes[criterion],
                decoration: const InputDecoration(labelText: 'Obavezna izmena'),
                textCapitalization: TextCapitalization.sentences,
                minLines: 1,
                maxLines: 4,
                onChanged: (value) {
                  _notes[criterion] = value;
                  _clearMessage();
                },
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Opiši potrebnu izmenu.'
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _optionalFeedback(ThesisSubmission submission) {
    final savedNotes = widget.work.commentsFor(
      widget.chapter.id,
      submission.version,
    );
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: const Text('Opcione napomene'),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      maintainState: true,
      children: [
        if (savedNotes.isNotEmpty)
          ThesisVersionFeedback(
            work: widget.work,
            chapter: widget.chapter,
            submission: submission,
            showCriteria: false,
          ),
        for (final note in _optionalNotes)
          Padding(
            key: ObjectKey(note),
            padding: const EdgeInsets.only(bottom: 8),
            child: TextFormField(
              initialValue: note.text,
              decoration: InputDecoration(
                labelText: note.category.label,
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () => _sendOptionalComment(note),
                      tooltip: 'Pošalji napomenu bez odluke',
                      icon: const Icon(Icons.send_outlined),
                    ),
                    IconButton(
                      onPressed: () =>
                          setState(() => _optionalNotes.remove(note)),
                      tooltip: 'Ukloni napomenu',
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              textCapitalization: TextCapitalization.sentences,
              minLines: 1,
              maxLines: 3,
              onChanged: (value) => note.text = value,
              validator: (value) => value == null || value.trim().isEmpty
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
                  _FeedbackDraft(ThesisFeedbackCategory.suggestion),
                ),
              ),
              child: const Text('Dodaj predlog'),
            ),
            TextButton(
              onPressed: () => setState(
                () => _optionalNotes.add(
                  _FeedbackDraft(ThesisFeedbackCategory.style),
                ),
              ),
              child: const Text('Dodaj napomenu o stilu'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _decisionActions() {
    return Material(
      color: SatisPalette.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_message case final message?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      message,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 4,
                children: [
                  OutlinedButton(
                    onPressed: () =>
                        _saveDecision(ThesisSubmissionStatus.changesRequested),
                    child: const Text('Zatraži izmene'),
                  ),
                  FilledButton(
                    onPressed: () =>
                        _saveDecision(ThesisSubmissionStatus.approved),
                    child: const Text('Odobri verziju'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
