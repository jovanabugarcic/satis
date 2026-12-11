import 'package:flutter/material.dart';

import 'core/theme/satis_theme.dart';
import 'models/student_work.dart';
import 'navigation/satis_shell.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/auth_form_screen.dart';
import 'screens/guest_welcome_screen.dart';
import 'screens/mentor_dashboard_screen.dart';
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
  StudentWork? _guestWork;

  Future<void> _openAuthForm(
    BuildContext context, {
    required bool isRegistration,
  }) async {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final user = await Navigator.of(context).push(
      MaterialPageRoute<DemoUser>(
        builder: (_) =>
            AuthFormScreen(auth: _auth, isRegistration: isRegistration),
      ),
    );
    if (!mounted || user == null) return;

    _guestWork?.dispose();
    setState(() {
      _guestWork = null;
      _user = user;
    });
  }

  void _continueAsGuest() {
    setState(() => _guestWork = StudentWork.demo());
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
    _guestWork?.dispose();
    setState(() {
      _user = null;
      _guestWork = null;
    });
  }

  @override
  void dispose() {
    _guestWork?.dispose();
    _workspace.dispose();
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
          thesisDocumentPicker: widget.thesisDocumentPicker,
          onSubmitThesis: (document) =>
              identical(_user, user) &&
              _workspace.submitThesis(
                user,
                fileName: document.fileName,
                pdfBytes: document.pdfBytes,
              ),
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

    void signIn() => _openAuthForm(context, isRegistration: false);
    final guestWork = _guestWork;
    if (guestWork != null) {
      return SatisShell(work: guestWork, onExit: _signOut, onSignIn: signIn);
    }

    return GuestWelcomeScreen(
      onSignIn: signIn,
      onRegister: () => _openAuthForm(context, isRegistration: true),
      onContinueAsGuest: _continueAsGuest,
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
