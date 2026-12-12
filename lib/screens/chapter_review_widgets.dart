import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';
import '../models/student_work.dart';
import '../models/thesis_submission.dart';

class ThesisChapterTile extends StatelessWidget {
  const ThesisChapterTile({
    required this.chapter,
    required this.child,
    super.key,
  });

  final ThesisChapter chapter;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final criteria = chapter.criteria.length;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        key: PageStorageKey<int>(chapter.id),
        leading: Icon(
          chapter.isClosed
              ? Icons.check_circle_outline
              : Icons.article_outlined,
          color: chapter.isClosed ? SatisPalette.closedText : SatisPalette.ink,
        ),
        title: Text(chapter.title),
        subtitle: Text(
          criteria == 0
              ? chapter.progressLabel
              : '${chapter.progressLabel} · ${chapter.fulfilledCriteria}/$criteria kriterijuma',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [child],
      ),
    );
  }
}

class CriteriaAgreementPanel extends StatelessWidget {
  const CriteriaAgreementPanel({
    required this.chapter,
    required this.participant,
    required this.onPropose,
    required this.onConfirm,
    super.key,
  });

  final ThesisChapter chapter;
  final ThesisParticipant participant;
  final bool Function(List<String>) onPropose;
  final bool Function(List<String>) onConfirm;

  void _showResult(BuildContext context, bool saved, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(saved ? message : 'Dogovor nije sačuvan.')),
    );
  }

  Future<void> _propose(BuildContext context) async {
    final draft = await showDialog<List<String>>(
      context: context,
      builder: (_) => _CriteriaDialog(criteria: chapter.criteria),
    );
    if (draft == null || !context.mounted) return;
    _showResult(context, onPropose(draft), 'Predlog kriterijuma je poslat.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final criteria = chapter.criteria;
    final author = chapter.proposedBy;
    if (criteria.isEmpty && !chapter.canEditCriteria) {
      return const SizedBox.shrink();
    }

    final description = switch ((chapter.criteriaConfirmed, author)) {
      (true, _) => 'Dogovor potvrđen',
      (_, ThesisParticipant.student) => 'Student je predložio kriterijume',
      (_, ThesisParticipant.mentor) => 'Mentor je predložio kriterijume',
      _ => 'Dogovorite 3–5 merljivih kriterijuma pre prve predaje.',
    };

    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: SatisPalette.lilac.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Kriterijumi za završetak', style: theme.titleSmall),
          const SizedBox(height: 4),
          Text(description, style: theme.bodySmall),
          for (final criterion in criteria)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(
                chapter.latestCriterionResults[criterion] == true
                    ? Icons.check_circle_outline
                    : Icons.circle_outlined,
                size: 18,
              ),
              title: Text(criterion),
            ),
          if (chapter.canEditCriteria)
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => _propose(context),
                  child: Text(
                    criteria.isEmpty
                        ? 'Predloži kriterijume'
                        : 'Predloži izmene',
                  ),
                ),
                if (chapter.awaitsConfirmationFrom(participant))
                  FilledButton.tonal(
                    onPressed: () => _showResult(
                      context,
                      onConfirm(criteria),
                      'Kriterijumi su potvrđeni.',
                    ),
                    child: const Text('Potvrdi kriterijume'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CriteriaDialog extends StatefulWidget {
  const _CriteriaDialog({required this.criteria});

  final List<String> criteria;

  @override
  State<_CriteriaDialog> createState() => _CriteriaDialogState();
}

class _CriteriaDialogState extends State<_CriteriaDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _draft = List.generate(
    ThesisChapter.maxCriteria,
    (index) => index < widget.criteria.length ? widget.criteria[index] : '',
  );
  String? _error;

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final criteria = _draft
        .map((title) => title.trim())
        .where((title) => title.isNotEmpty)
        .toList();
    if (criteria.map((title) => title.toLowerCase()).toSet().length !=
        criteria.length) {
      setState(() => _error = 'Svaki kriterijum treba da bude različit.');
      return;
    }
    Navigator.of(context).pop(criteria);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Predlog kriterijuma'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, title) in _draft.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextFormField(
                    initialValue: title,
                    decoration: InputDecoration(
                      labelText: index < ThesisChapter.minCriteria
                          ? 'Kriterijum ${index + 1}'
                          : 'Kriterijum ${index + 1} (opciono)',
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                    minLines: 1,
                    onChanged: (value) => _draft[index] = value,
                    validator: (value) =>
                        index < ThesisChapter.minCriteria &&
                            (value == null || value.trim().isEmpty)
                        ? 'Unesi kriterijum.'
                        : null,
                  ),
                ),
              if (_error case final error?)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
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
        FilledButton(onPressed: _save, child: const Text('Pošalji predlog')),
      ],
    );
  }
}

class ThesisVersionFeedback extends StatelessWidget {
  const ThesisVersionFeedback({
    required this.work,
    required this.chapter,
    required this.submission,
    this.onMarkCorrection,
    this.onRespondToSuggestion,
    super.key,
  });

  final StudentWork work;
  final ThesisChapter chapter;
  final ThesisSubmission submission;
  final void Function(String, bool)? onMarkCorrection;
  final void Function(MentorComment, SuggestionResponse?)?
  onRespondToSuggestion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final comments = work.commentsFor(chapter.id, submission.version).toList();
    final summaries = comments.where((comment) => comment.isReviewSummary);
    final notes = comments.where((comment) => !comment.isReviewSummary);
    final counts = {
      ThesisFeedbackCategory.required: submission.correctionNotes.length,
      for (final category in [
        ThesisFeedbackCategory.suggestion,
        ThesisFeedbackCategory.style,
      ])
        category: notes.where((note) => note.category == category).length,
    };
    final isActiveRevision = chapter.canMarkCorrections(submission);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (chapter.id != 0 && counts.values.any((count) => count > 0))
          Wrap(
            spacing: 6,
            children: [
              for (final entry in counts.entries)
                if (entry.value > 0)
                  ThesisFeedbackLabel(category: entry.key, count: entry.value),
            ],
          ),
        if (isActiveRevision && submission.correctionNotes.isNotEmpty)
          Text(
            chapter.openCorrections == 0
                ? 'Sve obavezne izmene su označene kao urađene.'
                : 'Preostale obavezne izmene · ${chapter.openCorrections}',
            style: theme.titleSmall,
          ),
        for (final comment in summaries.where(
          (comment) => comment.text != submission.status.label,
        ))
          _VersionNote(
            comment: comment,
            showCategory: submission.criterionResults.isEmpty,
          ),
        CriterionReviewResults(
          submission: submission,
          chapter: chapter,
          onMarkCorrection: isActiveRevision ? onMarkCorrection : null,
        ),
        for (final category in [
          ThesisFeedbackCategory.suggestion,
          ThesisFeedbackCategory.style,
        ])
          for (final comment in notes.where(
            (note) => note.category == category,
          ))
            _VersionNote(
              comment: comment,
              response: work.suggestionResponseFor(comment),
              onRespond:
                  category == ThesisFeedbackCategory.suggestion &&
                      chapter.canRespondToSuggestions(submission) &&
                      onRespondToSuggestion != null
                  ? (response) => onRespondToSuggestion!(comment, response)
                  : null,
            ),
      ],
    );
  }
}

class _VersionNote extends StatelessWidget {
  const _VersionNote({
    required this.comment,
    this.showCategory = true,
    this.response,
    this.onRespond,
  });

  final MentorComment comment;
  final bool showCategory;
  final SuggestionResponse? response;
  final void Function(SuggestionResponse?)? onRespond;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(comment.text, style: theme.bodyMedium),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              if (showCategory && comment.category != null)
                ThesisFeedbackLabel(category: comment.category!),
              Text(comment.authorName, style: theme.bodySmall),
            ],
          ),
          if (response case final choice?)
            Text(choice.label, style: theme.bodySmall),
          if (onRespond case final onChanged?)
            ThesisSuggestionActions(response: response, onChanged: onChanged),
        ],
      ),
    );
  }
}

class ThesisSuggestionActions extends StatelessWidget {
  const ThesisSuggestionActions({
    required this.response,
    required this.onChanged,
    super.key,
  });

  final SuggestionResponse? response;
  final ValueChanged<SuggestionResponse?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        FilterChip(
          label: const Text('Primeni'),
          selected: response == SuggestionResponse.applied,
          onSelected: (selected) =>
              onChanged(selected ? SuggestionResponse.applied : null),
        ),
        FilterChip(
          label: const Text('Zadrži svoje'),
          selected: response == SuggestionResponse.kept,
          onSelected: (selected) =>
              onChanged(selected ? SuggestionResponse.kept : null),
        ),
      ],
    );
  }
}

class CriterionReviewResults extends StatelessWidget {
  const CriterionReviewResults({
    required this.submission,
    required this.chapter,
    this.onMarkCorrection,
    super.key,
  });

  final ThesisSubmission submission;
  final ThesisChapter chapter;
  final void Function(String, bool)? onMarkCorrection;

  @override
  Widget build(BuildContext context) {
    final results = submission.criterionResults;
    if (results.isEmpty) return const SizedBox.shrink();

    final met = results.values.where((isMet) => isMet).length;
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          '$met/${results.length} kriterijuma ispunjeno',
          style: theme.titleSmall,
        ),
        for (final entry in results.entries)
          if (submission.correctionNotes[entry.key] case final note?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ThesisCorrectionNote(
                criterion: entry.key,
                note: note,
                isDone: chapter.isCorrectionDone(submission.version, entry.key),
                onChanged: onMarkCorrection == null
                    ? null
                    : (done) => onMarkCorrection!(entry.key, done),
              ),
            )
          else
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(
                Icons.check_circle_outline,
                color: SatisPalette.closedText,
                semanticLabel: 'Ispunjen kriterijum',
              ),
              title: Text(entry.key),
            ),
      ],
    );
  }
}

class ThesisCorrectionNote extends StatelessWidget {
  const ThesisCorrectionNote({
    super.key,
    required this.criterion,
    required this.note,
    required this.isDone,
    this.onChanged,
  });

  final String criterion;
  final String note;
  final bool isDone;
  final void Function(bool)? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SatisPalette.requiredBackground.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(criterion, style: theme.titleSmall),
          const SizedBox(height: 4),
          Text(note),
          if (isDone)
            Text('Student je označio kao urađeno', style: theme.bodySmall),
          if (onChanged != null)
            TextButton.icon(
              onPressed: () => onChanged!(!isDone),
              icon: Icon(isDone ? Icons.undo : Icons.check_circle_outline),
              label: Text(isDone ? 'Poništi oznaku' : 'Označi kao urađeno'),
            ),
        ],
      ),
    );
  }
}

class ThesisFeedbackLabel extends StatelessWidget {
  const ThesisFeedbackLabel({required this.category, this.count, super.key});

  final ThesisFeedbackCategory category;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (category) {
      ThesisFeedbackCategory.required => (
        SatisPalette.requiredBackground,
        SatisPalette.requiredText,
      ),
      ThesisFeedbackCategory.suggestion => (
        SatisPalette.suggestionBackground,
        SatisPalette.suggestionText,
      ),
      ThesisFeedbackCategory.style => (
        SatisPalette.styleBackground,
        SatisPalette.styleText,
      ),
    };
    return Chip(
      label: Text(count == null ? category.label : '${category.label} $count'),
      labelStyle: TextStyle(color: foreground),
      backgroundColor: background,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
