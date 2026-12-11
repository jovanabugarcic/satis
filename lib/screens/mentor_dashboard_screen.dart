import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';
import '../models/student_work.dart';
import '../models/thesis_submission.dart';
import '../services/demo_auth_service.dart';
import '../services/demo_workspace.dart';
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
                subtitle: Text(student.email),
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

  Future<void> _reviewSubmission(ThesisSubmission submission) async {
    final review = await showDialog<_ThesisReview>(
      context: context,
      builder: (_) => _ThesisReviewDialog(version: submission.version),
    );
    if (!mounted || review == null) return;

    final saved = widget.workspace.reviewThesis(
      widget.mentor,
      widget.student,
      version: submission.version,
      text: review.text,
      status: review.status,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(saved ? 'Pregled je sačuvan.' : 'Pregled nije sačuvan.'),
      ),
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
                    Text('Predati radovi', style: textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (work.submissions.isEmpty)
                      const Text('Student još nije predao rad.')
                    else
                      for (final submission in work.submissions)
                        _ThesisSubmissionCard(
                          key: ValueKey(submission.version),
                          submission: submission,
                          comments: comments.where(
                            (comment) =>
                                comment.submissionVersion == submission.version,
                          ),
                          onOpen: () => _openSubmission(submission),
                          onReview: () => _reviewSubmission(submission),
                        ),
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
    required this.comments,
    required this.onOpen,
    required this.onReview,
    super.key,
  });

  final ThesisSubmission submission;
  final Iterable<MentorComment> comments;
  final VoidCallback onOpen;
  final VoidCallback onReview;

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
                FilledButton.tonalIcon(
                  onPressed: onReview,
                  icon: const Icon(Icons.rate_review_outlined),
                  label: const Text('Pregledaj verziju'),
                ),
              ],
            ),
            for (final comment in comments) ...[
              const Divider(height: 20),
              _MentorCommentEntry(comment: comment),
            ],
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
        const SizedBox(height: 4),
        Text(comment.text),
      ],
    );
  }
}

typedef _ThesisReview = ({String text, ThesisSubmissionStatus? status});

class _ThesisReviewDialog extends StatefulWidget {
  const _ThesisReviewDialog({required this.version});

  final int version;

  @override
  State<_ThesisReviewDialog> createState() => _ThesisReviewDialogState();
}

class _ThesisReviewDialogState extends State<_ThesisReviewDialog> {
  final _formKey = GlobalKey<FormState>();
  String _comment = '';
  ThesisSubmissionStatus _status = ThesisSubmissionStatus.pending;

  void _saveReview() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();
    Navigator.of(context).pop<_ThesisReview>((
      text: _comment,
      status: _status == ThesisSubmissionStatus.pending ? null : _status,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text('Pregled verzije ${widget.version}'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<ThesisSubmissionStatus>(
              decoration: const InputDecoration(labelText: 'Ishod pregleda'),
              initialValue: _status,
              isExpanded: true,
              items: const [
                DropdownMenuItem(
                  value: ThesisSubmissionStatus.pending,
                  child: Text('Samo komentar'),
                ),
                DropdownMenuItem(
                  value: ThesisSubmissionStatus.changesRequested,
                  child: Text('Zatraži izmene'),
                ),
                DropdownMenuItem(
                  value: ThesisSubmissionStatus.approved,
                  child: Text('Odobri rad'),
                ),
              ],
              onChanged: (value) {
                if (value != null) _status = value;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Komentar uz verziju',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.sentences,
              minLines: 3,
              maxLines: 6,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Unesi komentar.'
                  : null,
              onSaved: (value) => _comment = value?.trim() ?? '',
            ),
          ],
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
