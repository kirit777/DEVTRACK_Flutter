import 'package:flutter/material.dart';
import 'package:dev_track/core/theme/app_theme.dart';

class AppNavDestination {
  const AppNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  static const List<AppNavDestination> destinations = [
    AppNavDestination(
      label: 'Home',
      icon: Icons.space_dashboard_outlined,
      selectedIcon: Icons.space_dashboard_rounded,
    ),
    AppNavDestination(
      label: 'Projects',
      icon: Icons.folder_copy_outlined,
      selectedIcon: Icons.folder_copy_rounded,
    ),
    AppNavDestination(
      label: 'Activity',
      icon: Icons.history_toggle_off_rounded,
      selectedIcon: Icons.history_rounded,
    ),
    AppNavDestination(
      label: 'Reports',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
    ),
    AppNavDestination(
      label: 'Settings',
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.border, width: 1),
        ),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onDestinationSelected,
        backgroundColor: colors.surface,
        elevation: 0,
        height: 64,
        indicatorColor: colors.accentSoft,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: destinations
            .map(
              (item) => NavigationDestination(
                icon: Icon(item.icon, color: colors.textSecondary, size: 21),
                selectedIcon: Icon(
                  item.selectedIcon,
                  color: colors.accent,
                  size: 21,
                ),
                label: item.label,
              ),
            )
            .toList(),
      ),
    );
  }
}