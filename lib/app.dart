import 'package:flutter/material.dart';

import 'core/theme/satis_theme.dart';
import 'navigation/satis_shell.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/public/auth_form_screen.dart';
import 'screens/public/guest_welcome_screen.dart';
import 'screens/mentor/mentor_dashboard_screen.dart';
import 'screens/public/results_demo_screen.dart';
import 'services/demo_auth_service.dart';
import 'services/demo_workspace.dart';
import 'services/thesis_document_picker.dart';

class SatisApp extends StatefulWidget {
  const SatisApp({this.thesisDocumentPicker = pickThesisDocument, super.key});

  final ThesisDocumentPicker thesisDocumentPicker;

  @override
  State<SatisApp> createState() => _SatisAppState();
}

class _SatisAppState extends State<SatisApp> {
  final _auth = DemoAuthService();
  late final _workspace = DemoWorkspace(_auth);
  DemoUser? _user;

  Future<void> _openAuthForm(
    BuildContext context, {
    required bool isRegistration,
  }) async {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final navigator = Navigator.of(context);
    final user = await navigator.push(
      MaterialPageRoute<DemoUser>(
        builder: (_) =>
            AuthFormScreen(auth: _auth, isRegistration: isRegistration),
      ),
    );
    if (!mounted || user == null) return;

    navigator.popUntil((route) => route.isFirst);
    setState(() => _user = user);
  }

  void _openDemo(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (demoContext) => ResultsDemoScreen(
          onSignIn: () => _openAuthForm(demoContext, isRegistration: false),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final user = _user;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Potvrdi odjavu'),
        content: const Text('Želiš li da se odjaviš?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Otkaži'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Odjavi se'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true && _user == user) _signOut();
  }

  void _signOut() {
    setState(() => _user = null);
  }

  @override
  void dispose() {
    _workspace.dispose();
    _auth.dispose();
    super.dispose();
  }

  Widget _buildHome(BuildContext context) {
    final user = _user;
    if (user != null) {
      return switch (user.role) {
        UserRole.student => SatisShell(
          key: ObjectKey(user),
          student: user,
          work: _workspace.studentWork(user)!,
          auth: _auth,
          thesisDocumentPicker: widget.thesisDocumentPicker,
          workspace: _workspace,
          onExit: () => _confirmSignOut(context),
        ),
        UserRole.mentor => MentorDashboardScreen(
          mentor: user,
          auth: _auth,
          workspace: _workspace,
          onSignOut: () => _confirmSignOut(context),
        ),
        UserRole.administrator => AdminDashboardScreen(
          administrator: user,
          auth: _auth,
          onSignOut: () => _confirmSignOut(context),
        ),
      };
    }

    return GuestWelcomeScreen(
      onSignIn: () => _openAuthForm(context, isRegistration: false),
      onRegister: () => _openAuthForm(context, isRegistration: true),
      onShowDemo: () => _openDemo(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Satis',
      debugShowCheckedModeBanner: false,
      theme: SatisTheme.light,
      home: Builder(builder: _buildHome),
    );
  }
}
