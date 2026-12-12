import 'package:flutter/material.dart';

import '../models/student_work.dart';
import 'chapter_review_widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({
    required this.work,
    required this.bottomNavigationBar,
    super.key,
  });

  final StudentWork work;
  final Widget bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: bottomNavigationBar,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            Text(
              'Obaveštenja',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            _MentorFeedback(work: work),
          ],
        ),
      ),
    );
  }
}

class _MentorFeedback extends StatelessWidget {
  const _MentorFeedback({required this.work});

  final StudentWork work;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final comments = work.comments;
    if (comments.isEmpty) {
      return Text('Još nema komentara mentora.', style: theme.bodyMedium);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Komentari mentora', style: theme.titleMedium),
        const SizedBox(height: 12),
        for (final comment in comments)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(comment.authorName, style: theme.titleMedium),
                  if (comment.submissionVersion case final version?) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${work.chapterById(comment.chapterId)?.title ?? 'Završni rad'} · Verzija $version',
                      style: theme.bodySmall,
                    ),
                    if (comment.category case final category?)
                      ThesisFeedbackLabel(category: category),
                  ],
                  const SizedBox(height: 6),
                  Text(comment.text, style: theme.bodyMedium),
                  const SizedBox(height: 8),
                  Text(
                    '${comment.createdAt.day}. ${comment.createdAt.month}. ${comment.createdAt.year}.',
                    style: theme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
