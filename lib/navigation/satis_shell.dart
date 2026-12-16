import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';
import '../models/student_work.dart';
import '../screens/student/mentor_directory_screen.dart';
import '../screens/shared/notifications_screen.dart';
import '../screens/student/obligations_screen.dart';
import '../screens/student/student_chapter_screen.dart';
import '../screens/student/student_chapters_screen.dart';
import '../screens/student/student_dashboard_screen.dart';
import '../services/demo_auth_service.dart';
import '../services/demo_workspace.dart';
import '../services/thesis_document_picker.dart';

class SatisShell extends StatefulWidget {
  const SatisShell({
    required this.work,
    required this.onExit,
    required this.student,
    required this.auth,
    required this.thesisDocumentPicker,
    required this.workspace,
    super.key,
  });

  final StudentWork work;
  final VoidCallback onExit;
  final DemoUser student;
  final DemoAuthService auth;
  final ThesisDocumentPicker thesisDocumentPicker;
  final DemoWorkspace workspace;

  @override
  State<SatisShell> createState() => _SatisShellState();
}

enum _StudentTab { overview, chapters, obligations }

class _SatisShellState extends State<SatisShell> {
  _StudentTab _selectedTab = _StudentTab.overview;

  void _openChapter(ThesisChapter chapter, {int? version}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentChapterScreen(
          work: widget.work,
          chapter: chapter,
          student: widget.student,
          workspace: widget.workspace,
          pickDocument: widget.thesisDocumentPicker,
          focusedVersion: version,
        ),
      ),
    );
  }

  void _openVersion(ThesisChapter chapter, int version) {
    final isApprovedChapter =
        chapter.id != 0 &&
        chapter.isClosed &&
        chapter.latest?.version == version;
    _openChapter(chapter, version: isApprovedChapter ? null : version);
  }

  void _openTask(CriterionTask task) {
    final chapter = task.chapter;
    _openChapter(chapter, version: chapter.id == 0 ? task.version : null);
  }

  void _openMentors() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            MentorDirectoryScreen(auth: widget.auth, student: widget.student),
      ),
    );
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsScreen(
          auth: widget.auth,
          recipient: widget.student,
          work: widget.work,
          onOpenVersion: _openVersion,
          onOpenMentorshipNotification: (_) => _openMentors(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_outline, color: SatisPalette.ink),
            const SizedBox(width: 8),
            Text(
              'satis',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontSize: 22, letterSpacing: -0.8),
            ),
          ],
        ),
        actions: [
          NotificationsButton(
            auth: widget.auth,
            recipient: widget.student,
            onPressed: _openNotifications,
          ),
          IconButton(
            onPressed: widget.onExit,
            tooltip: 'Odjavi se',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        backgroundColor: SatisPalette.surface,
        indicatorColor: SatisPalette.closedBackground,
        selectedIndex: _selectedTab.index,
        onDestinationSelected: (index) =>
            setState(() => _selectedTab = _StudentTab.values[index]),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Pregled',
          ),
          NavigationDestination(
            icon: Icon(Icons.article_outlined),
            selectedIcon: Icon(Icons.article),
            label: 'Rad',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Obaveze',
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.work, widget.auth]),
        builder: (context, _) {
          return IndexedStack(
            index: _selectedTab.index,
            children: [
              StudentDashboardScreen(
                work: widget.work,
                studentName: widget.student.name,
                mentorName: widget.workspace
                    .mentorForStudent(widget.student)
                    ?.name,
                onOpenMentors: _openMentors,
                onOpenChapter: _openChapter,
                onOpenChapters: () =>
                    setState(() => _selectedTab = _StudentTab.chapters),
              ),
              StudentChaptersScreen(
                work: widget.work,
                student: widget.student,
                workspace: widget.workspace,
                onOpenChapter: _openChapter,
              ),
              ObligationsScreen(work: widget.work, onOpenTask: _openTask),
            ],
          );
        },
      ),
    );
  }
}
