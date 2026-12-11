import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';
import '../models/student_work.dart';
import '../screens/notifications_screen.dart';
import '../screens/obligations_screen.dart';
import '../screens/student_dashboard_screen.dart';
import '../services/demo_auth_service.dart';
import '../services/thesis_document_picker.dart';

class SatisShell extends StatefulWidget {
  const SatisShell({
    required this.work,
    required this.onExit,
    this.onSignIn,
    this.student,
    this.thesisDocumentPicker,
    this.onSubmitThesis,
    super.key,
  });

  final StudentWork work;
  final VoidCallback onExit;
  final VoidCallback? onSignIn;
  final DemoUser? student;
  final ThesisDocumentPicker? thesisDocumentPicker;
  final bool Function(PickedThesisDocument)? onSubmitThesis;

  @override
  State<SatisShell> createState() => _SatisShellState();
}

class _SatisShellState extends State<SatisShell> {
  int _selectedIndex = 0;

  static const _destinations = [
    (
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      label: 'Pregled',
    ),
    (
      icon: Icons.checklist_outlined,
      selectedIcon: Icons.checklist,
      label: 'Obaveze',
    ),
    (
      icon: Icons.notifications_outlined,
      selectedIcon: Icons.notifications,
      label: 'Obaveštenja',
    ),
  ];

  Widget _buildBottomNavigationBar(BuildContext context) {
    return SafeArea(
      top: false,
      child: Material(
        color: SatisPalette.surface,
        elevation: 8,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List.generate(_destinations.length, (index) {
              final destination = _destinations[index];
              final selected = _selectedIndex == index;
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _selectedIndex = index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        selected ? destination.selectedIcon : destination.icon,
                        color: selected
                            ? SatisPalette.ink
                            : SatisPalette.mutedText,
                        size: 23,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        destination.label,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: selected
                              ? SatisPalette.ink
                              : SatisPalette.mutedText,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.work,
      builder: (context, _) {
        final navigationBar = _buildBottomNavigationBar(context);
        final pages = [
          StudentDashboardScreen(
            work: widget.work,
            studentName: widget.student?.name,
            thesisDocumentPicker: widget.thesisDocumentPicker,
            onSubmitThesis: widget.onSubmitThesis,
            onExit: widget.onExit,
            onSignIn: widget.onSignIn,
            onOpenNotifications: () => setState(() => _selectedIndex = 2),
            onOpenObligations: () => setState(() => _selectedIndex = 1),
            bottomNavigationBar: navigationBar,
          ),
          ObligationsScreen(
            work: widget.work,
            bottomNavigationBar: navigationBar,
          ),
          NotificationsScreen(
            work: widget.student == null ? null : widget.work,
            onOpenObligations: () => setState(() => _selectedIndex = 1),
            bottomNavigationBar: navigationBar,
          ),
        ];
        return IndexedStack(
          index: _selectedIndex,
          children: [
            // Only the active Scaffold participates in route animations.
            for (final (index, page) in pages.indexed)
              HeroMode(enabled: index == _selectedIndex, child: page),
          ],
        );
      },
    );
  }
}
