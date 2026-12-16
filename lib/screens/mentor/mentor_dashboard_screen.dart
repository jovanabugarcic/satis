import 'package:flutter/material.dart';

import '../../core/theme/satis_palette.dart';
import '../../models/student_work.dart';
import '../../models/thesis_submission.dart';
import '../../services/demo_auth_service.dart';
import '../../services/demo_workspace.dart';
import '../../widgets/chapter_review_widgets.dart';
import 'mentor_review_screen.dart';
import '../shared/notifications_screen.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mentorski pregled'),
        actions: [
          NotificationsButton(
            auth: auth,
            recipient: mentor,
            onPressed: () => _openNotifications(context),
          ),
          IconButton(
            onPressed: onSignOut,
            icon: const Icon(Icons.logout),
            tooltip: 'Odjavi se',
          ),
        ],
      ),
      body: ListenableBuilder(listenable: auth, builder: _buildOverview),
    );
  }

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (inboxContext) => NotificationsScreen(
          auth: auth,
          recipient: mentor,
          onOpenMentorshipNotification: (notification) =>
              _openRequest(inboxContext, notification),
        ),
      ),
    );
  }

  void _openRequest(BuildContext context, MentorshipNotification notification) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: auth,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child:
                auth.mentorshipNotificationsFor(mentor).contains(notification)
                ? _requestCard(
                    context,
                    notification.sender,
                    onDecided: () => Navigator.of(sheetContext).pop(),
                  )
                : const Text('Zahtev više nije na čekanju.'),
          ),
        ),
      ),
    );
  }

  Widget _buildOverview(BuildContext context, Widget? _) {
    final students = auth.assignedStudents(mentor);
    final requests = auth.pendingMentorRequests(mentor);
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Text(mentor.name, style: textTheme.bodyMedium),
        const SizedBox(height: 16),
        Text('Zahtevi za mentorstvo', style: textTheme.titleLarge),
        const SizedBox(height: 8),
        if (requests.isEmpty) const Text('Nema novih zahteva.'),
        for (final student in requests) _requestCard(context, student),
        const SizedBox(height: 16),
        Text('Dodeljeni studenti', style: textTheme.headlineSmall),
        const SizedBox(height: 12),
        if (students.isEmpty) const Text('Trenutno nema dodeljenih studenata.'),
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
    );
  }

  Widget _requestCard(
    BuildContext context,
    DemoUser student, {
    VoidCallback? onDecided,
  }) {
    final title = workspace.thesisTitleForMentorRequest(mentor, student);
    final theme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(student.name, style: theme.titleMedium),
            Text(student.email, style: theme.bodySmall),
            if (title != null && title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(title),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton(
                  onPressed: () => _decideRequest(
                    context,
                    student,
                    accept: true,
                    onDecided: onDecided,
                  ),
                  child: const Text('Prihvati zahtev'),
                ),
                OutlinedButton(
                  onPressed: () => _decideRequest(
                    context,
                    student,
                    accept: false,
                    onDecided: onDecided,
                  ),
                  child: const Text('Odbij zahtev'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _decideRequest(
    BuildContext context,
    DemoUser student, {
    required bool accept,
    VoidCallback? onDecided,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    final saved = auth.decideMentorRequest(mentor, student, accept: accept);
    if (saved) onDecided?.call();
    final message = !saved
        ? 'Zahtev više nije dostupan.'
        : accept
        ? 'Zahtev je prihvaćen.'
        : 'Zahtev je odbijen.';
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

({int reviews, int criteriaToSet}) _pendingWork(StudentWork work) {
  final chapters = [...work.chapters, work.wholeThesis];
  return (
    reviews: chapters
        .where(
          (chapter) => chapter.latest?.status == ThesisSubmissionStatus.pending,
        )
        .length,
    criteriaToSet: chapters
        .where(
          (chapter) =>
              chapter.requiresCriteria &&
              chapter.canEditCriteria &&
              !chapter.hasCriteria,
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
            if (queue.criteriaToSet > 0)
              'Kriterijumi čekaju mentora · ${queue.criteriaToSet}',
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

  Future<void> _openReview(
    StudentWork work,
    ThesisChapter chapter,
    ThesisSubmission submission,
  ) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ScaffoldMessenger(
          child: MentorReviewScreen(
            work: work,
            chapter: chapter,
            version: submission.version,
            mentor: widget.mentor,
            student: widget.student,
            workspace: widget.workspace,
          ),
        ),
      ),
    );
    if (mounted && saved == true) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pregled je sačuvan.')));
    }
  }

  Widget _chapterPanel(StudentWork work, ThesisChapter chapter) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(chapter.roundLabel),
        const SizedBox(height: 8),
        if (chapter.canEditCriteria)
          MentorCriteriaPanel(
            chapter: chapter,
            onSave: (titles) => widget.workspace.setCriteria(
              widget.mentor,
              widget.student,
              chapter.id,
              titles,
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
            canReview: chapter.canReview(submission),
            onOpen: () => _openReview(work, chapter, submission),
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
                    if (queue.reviews > 0 || queue.criteriaToSet > 0)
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
                            if (queue.criteriaToSet > 0)
                              Chip(
                                label: Text(
                                  'Kriterijumi čekaju mentora · ${queue.criteriaToSet}',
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
                    if (work.wholeThesis.submissions.isNotEmpty)
                      ExpansionTile(
                        title: const Text('Ranije predaje celog rada'),
                        children: [_chapterPanel(work, work.wholeThesis)],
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
    required this.canReview,
    required this.onOpen,
    super.key,
  });

  final ThesisSubmission submission;
  final bool canReview;
  final VoidCallback onOpen;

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
            if (canReview)
              FilledButton.tonalIcon(
                onPressed: onOpen,
                icon: const Icon(Icons.rate_review_outlined),
                label: const Text('Pregledaj verziju'),
              )
            else
              TextButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.article_outlined),
                label: const Text('Otvori pregled'),
              ),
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

String _formatDate(DateTime date) =>
    '${date.day}. ${date.month}. ${date.year}.';
