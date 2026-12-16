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
        subtitle: Text(chapter.summaryLabel),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [child],
      ),
    );
  }
}

class MentorCriteriaPanel extends StatelessWidget {
  const MentorCriteriaPanel({
    required this.chapter,
    required this.onSave,
    super.key,
  });

  final ThesisChapter chapter;
  final bool Function(List<String>) onSave;

  Future<void> _editCriteria(BuildContext context) async {
    final criteria = await showDialog<List<String>>(
      context: context,
      builder: (_) => _CriteriaDialog(criteria: chapter.criteria),
    );
    if (criteria == null || !context.mounted) return;
    final saved = onSave(criteria);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved ? 'Kriterijumi su sačuvani.' : 'Kriterijumi nisu sačuvani.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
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
          Text(
            chapter.hasCriteria
                ? 'Kriterijumi su dostupni studentu.'
                : 'Postavi 3–5 merljivih kriterijuma pre prve predaje.',
            style: theme.bodySmall,
          ),
          for (final criterion in chapter.criteria)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(Icons.circle_outlined, size: 18),
              title: Text(criterion),
            ),
          TextButton(
            onPressed: () => _editCriteria(context),
            child: Text(
              chapter.hasCriteria
                  ? 'Izmeni kriterijume'
                  : 'Postavi kriterijume',
            ),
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
      title: const Text('Kriterijumi za završetak'),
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
        FilledButton(
          onPressed: _save,
          child: const Text('Sačuvaj kriterijume'),
        ),
      ],
    );
  }
}

class CriterionTaskTile extends StatelessWidget {
  const CriterionTaskTile({
    required this.task,
    this.onOpen,
    this.onMark,
    super.key,
  });

  final CriterionTask task;
  final VoidCallback? onOpen;
  final ValueChanged<bool>? onMark;

  @override
  Widget build(BuildContext context) {
    final status = task.status;
    final done = status == CriterionTaskStatus.reported;
    final approved = status == CriterionTaskStatus.approved;
    final needsChanges =
        status == CriterionTaskStatus.changesRequested ||
        status == CriterionTaskStatus.discuss;
    final marker = onMark;
    final contextLabel = [
      task.chapter.title,
      if (task.version case final version?) 'Verzija $version',
    ].join(' · ');
    final theme = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      color: needsChanges
          ? SatisPalette.requiredBackground
          : SatisPalette.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: Icon(
              approved || done
                  ? Icons.check_circle_outline
                  : needsChanges
                  ? Icons.edit_note
                  : Icons.circle_outlined,
              color: approved || done
                  ? SatisPalette.closedText
                  : needsChanges
                  ? SatisPalette.requiredText
                  : SatisPalette.mutedText,
            ),
            title: Text(task.criterion),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (onOpen != null) Text(contextLabel),
                if (task.note case final note?) Text(note),
                Text(status.label, style: theme.bodySmall),
              ],
            ),
            trailing: onOpen != null ? const Icon(Icons.chevron_right) : null,
            onTap: onOpen,
          ),
          if (marker != null)
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 6),
              child: TextButton.icon(
                onPressed: () => marker(!done),
                icon: Icon(done ? Icons.undo : Icons.check_circle_outline),
                label: Text(done ? 'Poništi oznaku' : 'Označi kao urađeno'),
              ),
            ),
        ],
      ),
    );
  }
}

class ThesisVersionFeedback extends StatelessWidget {
  const ThesisVersionFeedback({
    required this.work,
    required this.chapter,
    required this.submission,
    this.onRespondToSuggestion,
    this.onOpenPdfComment,
    this.showCriteria = true,
    super.key,
  });

  final StudentWork work;
  final ThesisChapter chapter;
  final ThesisSubmission submission;
  final bool showCriteria;
  final void Function(MentorComment, SuggestionResponse?)?
  onRespondToSuggestion;
  final ValueChanged<MentorComment>? onOpenPdfComment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final comments = work.commentsFor(chapter.id, submission.version).toList();
    final summaries = comments.where((comment) => comment.isReviewSummary);
    final notes = comments.where((comment) => !comment.isReviewSummary);
    final counts = {
      if (showCriteria)
        ThesisFeedbackCategory.required: submission.correctionNotes.length,
      for (final category in [
        ThesisFeedbackCategory.suggestion,
        ThesisFeedbackCategory.style,
      ])
        category: notes.where((note) => note.category == category).length,
    };
    final needsNewVersion =
        identical(chapter.latest, submission) &&
        submission.status == ThesisSubmissionStatus.changesRequested;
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
        if (showCriteria &&
            needsNewVersion &&
            submission.correctionNotes.isNotEmpty)
          Text(
            'Preostale obavezne izmene · ${submission.correctionNotes.length}',
            style: theme.titleSmall,
          ),
        for (final comment in summaries.where(
          (comment) => comment.text != submission.status.label,
        ))
          _VersionNote(
            comment: comment,
            showCategory: submission.criterionResults.isEmpty,
          ),
        if (showCriteria)
          CriterionReviewResults(submission: submission, chapter: chapter),
        if (onOpenPdfComment case final openPdfComment?)
          for (final comment in notes)
            if (comment.pdfAnchor case final anchor?)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.mode_comment_outlined),
                title: Text(comment.text),
                subtitle: Text('PDF · Strana ${anchor.page}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openPdfComment(comment),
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
    super.key,
  });

  final ThesisSubmission submission;
  final ThesisChapter chapter;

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
