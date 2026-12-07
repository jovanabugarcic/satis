import 'package:flutter/material.dart';

import '../core/theme/satis_palette.dart';
import '../screens/notifications_screen.dart';
import '../screens/obligations_screen.dart';
import '../screens/student_dashboard_screen.dart';

class SatisShell extends StatefulWidget {
  const SatisShell({super.key});

  @override
  State<SatisShell> createState() => _SatisShellState();
}

class _SatisShellState extends State<SatisShell> {
  int _selectedIndex = 0;

  static const _destinations = [
    (icon: Icons.dashboard_outlined, selectedIcon: Icons.dashboard, label: 'Pregled'),
    (icon: Icons.checklist_outlined, selectedIcon: Icons.checklist, label: 'Obaveze'),
    (icon: Icons.notifications_outlined, selectedIcon: Icons.notifications, label: 'Obaveštenja'),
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
                        color: selected ? SatisPalette.ink : SatisPalette.mutedText,
                        size: 23,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        destination.label,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: selected ? SatisPalette.ink : SatisPalette.mutedText,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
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
    final navigationBar = _buildBottomNavigationBar(context);
    final pages = [
      StudentDashboardScreen(
        onOpenNotifications: () => setState(() => _selectedIndex = 2),
        onOpenObligations: () => setState(() => _selectedIndex = 1),
        bottomNavigationBar: navigationBar,
      ),
      ObligationsScreen(bottomNavigationBar: navigationBar),
      NotificationsScreen(
        onOpenObligations: () => setState(() => _selectedIndex = 1),
        bottomNavigationBar: navigationBar,
      ),
    ];

    return IndexedStack(index: _selectedIndex, children: pages);
  }
}
