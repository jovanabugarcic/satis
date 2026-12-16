import 'package:flutter/material.dart';

import '../../models/student_work.dart';
import '../../models/thesis_submission.dart';
import '../../services/demo_auth_service.dart';

class NotificationsButton extends StatelessWidget {
  const NotificationsButton({
    required this.auth,
    required this.recipient,
    required this.onPressed,
    super.key,
  });

  final DemoAuthService auth;
  final DemoUser recipient;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final unread = auth.hasUnreadMentorshipNotifications(recipient);
        return IconButton(
          tooltip: 'Obaveštenja',
          icon: Badge(
            isLabelVisible: unread,
            child: Icon(
              Icons.notifications_none,
              semanticLabel: unread ? 'Nova obaveštenja' : null,
            ),
          ),
          onPressed: () {
            auth.markMentorshipNotificationsRead(recipient);
            onPressed();
          },
        );
      },
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({
    required this.auth,
    required this.recipient,
    required this.onOpenMentorshipNotification,
    this.work,
    this.onOpenVersion,
    super.key,
  });

  final DemoAuthService auth;
  final DemoUser recipient;
  final ValueChanged<MentorshipNotification> onOpenMentorshipNotification;
  final StudentWork? work;
  final void Function(ThesisChapter, int)? onOpenVersion;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Obaveštenja')),
      body: ListenableBuilder(
        listenable: Listenable.merge([auth, work]),
        builder: (context, _) {
          final entries = [
            for (final notification in auth.mentorshipNotificationsFor(
              recipient,
            ))
              (
                createdAt: notification.createdAt,
                tile: _mentorshipNotification(notification),
              ),
            ..._thesisNotifications(),
          ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              if (entries.isEmpty) const Text('Još nema obaveštenja.'),
              for (final entry in entries) entry.tile,
            ],
          );
        },
      ),
    );
  }

  Iterable<({DateTime createdAt, Widget tile})> _thesisNotifications() sync* {
    final thesisWork = work;
    if (thesisWork == null) return;
    final displayedVersions = <(int, int)>{};
    for (final comment in thesisWork.comments) {
      final version = comment.submissionVersion;
      if (version == null) {
        yield (
          createdAt: comment.createdAt,
          tile: _GeneralComment(comment: comment),
        );
      } else if (displayedVersions.add((comment.chapterId, version))) {
        final chapter = thesisWork.chapterById(comment.chapterId);
        if (chapter == null) continue;
        yield (
          createdAt: comment.createdAt,
          tile: _versionNotification(chapter, version, comment.createdAt),
        );
      }
    }
  }

  Widget _mentorshipNotification(MentorshipNotification notification) {
    final (title, icon) = switch (notification.kind) {
      MentorshipNotificationKind.request => (
        'Novi zahtev za mentorstvo',
        Icons.person_add_outlined,
      ),
      MentorshipNotificationKind.accepted => (
        'Zahtev za mentorstvo je prihvaćen',
        Icons.check_circle_outline,
      ),
      MentorshipNotificationKind.declined => (
        'Zahtev za mentorstvo je odbijen',
        Icons.person_outline,
      ),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(
          '${notification.sender.name} · ${_formatDate(notification.createdAt)}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => onOpenMentorshipNotification(notification),
      ),
    );
  }

  Widget _versionNotification(
    ThesisChapter chapter,
    int version,
    DateTime date,
  ) {
    final submission = chapter.submissionForVersion(version);
    final title = switch (submission?.status) {
      ThesisSubmissionStatus.changesRequested => 'Mentor je zatražio izmene',
      ThesisSubmissionStatus.approved => 'Mentor je odobrio verziju',
      ThesisSubmissionStatus.revisionLimitReached =>
        'Treća verzija nije odobrena',
      _ => 'Nova povratna informacija',
    };
    final corrections = submission?.correctionNotes.length ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.rate_review_outlined),
        title: Text(title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${chapter.title} · Verzija $version'),
            if (corrections > 0) Text('Obavezne izmene · $corrections'),
            Text(_formatDate(date)),
          ],
        ),
        trailing: submission == null ? null : const Icon(Icons.chevron_right),
        onTap: submission == null || onOpenVersion == null
            ? null
            : () => onOpenVersion!(chapter, version),
      ),
    );
  }
}

class _GeneralComment extends StatelessWidget {
  const _GeneralComment({required this.comment});

  final MentorComment comment;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.chat_bubble_outline),
        title: Text(comment.authorName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(comment.text),
            const SizedBox(height: 4),
            Text(_formatDate(comment.createdAt)),
          ],
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day}. ${date.month}. ${date.year}.';
