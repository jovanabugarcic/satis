import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';
import '../services/demo_auth_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    required this.administrator,
    required this.auth,
    required this.onSignOut,
    super.key,
  });

  final DemoUser administrator;
  final DemoAuthService auth;
  final VoidCallback onSignOut;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Future<void> _editUser(DemoUser user) async {
    var role = user.role;
    var isActive = user.isActive;
    final changes = await showDialog<({UserRole role, bool isActive})>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text(user.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<UserRole>(
                initialValue: role,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Uloga'),
                items: [
                  for (final option in UserRole.values)
                    DropdownMenuItem(value: option, child: Text(option.label)),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => role = value);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aktivan nalog'),
                value: isActive,
                onChanged: (value) => setDialogState(() => isActive = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Otkaži'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop((role: role, isActive: isActive)),
              child: const Text('Sačuvaj'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || changes == null) return;
    final saved = widget.auth.updateUser(
      widget.administrator,
      user,
      role: changes.role,
      isActive: changes.isActive,
    );
    _showResult(saved ? 'Nalog je ažuriran.' : 'Izmena naloga nije dostupna.');
  }

  Future<void> _selectMentor(DemoUser student, List<DemoUser> mentors) async {
    final currentMentor = widget.auth.mentorFor(widget.administrator, student);
    final selectedEmail = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Mentor za ${student.name}'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(''),
            child: const Text('Bez mentora'),
          ),
          for (final mentor in mentors)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(mentor.email),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(mentor.name),
                subtitle: Text(mentor.email),
                trailing: mentor.email == currentMentor?.email
                    ? const Icon(Icons.check, semanticLabel: 'Dodeljen mentor')
                    : null,
              ),
            ),
        ],
      ),
    );

    if (!mounted || selectedEmail == null) return;
    final mentor = mentors
        .where((user) => user.email == selectedEmail)
        .firstOrNull;
    final saved = widget.auth.assignMentor(
      widget.administrator,
      student,
      mentor,
    );
    _showResult(
      saved ? 'Dodela mentora je ažurirana.' : 'Dodela mentora nije dostupna.',
    );
  }

  void _showResult(String message) {
    setState(() {});
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final users = widget.auth.usersFor(widget.administrator);
    final mentors = users
        .where((user) => user.role == UserRole.mentor && user.isActive)
        .toList();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Korisnici'),
        actions: [
          IconButton(
            onPressed: widget.onSignOut,
            tooltip: 'Odjavi se',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            Text(widget.administrator.name, style: textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text('Administrator', style: textTheme.bodySmall),
            const SizedBox(height: 20),
            for (final user in users) ...[
              _buildUserCard(context, user, mentors),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildUserCard(
    BuildContext context,
    DemoUser user,
    List<DemoUser> mentors,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final ownAccount = user.email == widget.administrator.email;
    final activeStudent = user.role == UserRole.student && user.isActive;
    final mentor = activeStudent
        ? widget.auth.mentorFor(widget.administrator, user)
        : null;

    return Card(
      key: ValueKey(user.email),
      margin: EdgeInsets.zero,
      color: SatisPalette.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.name, style: textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(user.email, style: textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(
              '${user.role.label} · ${user.isActive ? 'Aktivan' : 'Neaktivan'}',
            ),
            if (ownAccount) const Text('Tvoj nalog'),
            if (activeStudent)
              Text(switch (mentor) {
                null => 'Mentor nije dodeljen',
                DemoUser(:final name, isActive: true) => 'Mentor je $name',
                DemoUser(:final name) => 'Mentor je $name (neaktivan)',
              }, style: textTheme.bodySmall),
            if (!ownAccount)
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => _editUser(user),
                    child: const Text('Izmeni nalog'),
                  ),
                  if (activeStudent && (mentor != null || mentors.isNotEmpty))
                    TextButton(
                      onPressed: () => _selectMentor(user, mentors),
                      child: Text(
                        mentor == null ? 'Dodeli mentora' : 'Promeni mentora',
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
