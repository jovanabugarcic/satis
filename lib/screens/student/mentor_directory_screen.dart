import 'package:flutter/material.dart';

import '../../services/demo_auth_service.dart';

class MentorDirectoryScreen extends StatelessWidget {
  const MentorDirectoryScreen({
    required this.auth,
    required this.student,
    super.key,
  });

  final DemoAuthService auth;
  final DemoUser student;

  void _sendRequest(BuildContext context, DemoUser mentor) {
    if (auth.requestMentor(student, mentor)) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Slanje zahteva trenutno nije dostupno.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mentori')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: auth,
          builder: (context, _) {
            final mentor = auth.assignedMentor(student);
            final options = auth.mentorOptionsFor(student);
            final theme = Theme.of(context).textTheme;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                if (mentor != null)
                  Text(
                    'Tvoj mentor je ${mentor.name}.',
                    style: theme.titleLarge,
                  )
                else if (options.isEmpty)
                  const Text('Trenutno nema dostupnih mentora.')
                else ...[
                  Text('Zahtev za mentorstvo', style: theme.titleLarge),
                  const SizedBox(height: 6),
                  const Text('Izaberi kome želiš da pošalješ zahtev.'),
                  const SizedBox(height: 12),
                  for (final option in options)
                    Card(
                      key: ValueKey(option.mentor.email),
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(option.mentor.name, style: theme.titleMedium),
                            Text(option.mentor.email, style: theme.bodySmall),
                            const SizedBox(height: 8),
                            if (option.status == MentorRequestStatus.pending)
                              const Text('Zahtev na čekanju')
                            else ...[
                              if (option.status == MentorRequestStatus.declined)
                                const Text('Zahtev je odbijen'),
                              OutlinedButton(
                                onPressed: () =>
                                    _sendRequest(context, option.mentor),
                                child: Text(
                                  option.status == MentorRequestStatus.declined
                                      ? 'Pošalji ponovo'
                                      : 'Pošalji zahtev',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
