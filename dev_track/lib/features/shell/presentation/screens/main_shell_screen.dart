import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/widgets/app_bottom_navigation.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onSelectTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= AppConstants.tabletBreakpoint;
    final isDesktop = width >= AppConstants.desktopBreakpoint;
    final colors = context.colors;

    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _onSelectTab,
              backgroundColor: colors.surface,
              indicatorColor: colors.accentSoft,
              extended: isDesktop,
              labelType: isDesktop
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.terminal_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                    if (isDesktop) ...[
                      const SizedBox(width: 10),
                      Text(
                        AppConstants.appName,
                        style: context.textTheme.titleLarge,
                      ),
                    ],
                  ],
                ),
              ),
              destinations: AppBottomNavigation.destinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: Icon(d.icon, color: colors.textSecondary),
                      selectedIcon: Icon(d.selectedIcon, color: colors.accent),
                      label: Text(d.label),
                    ),
                  )
                  .toList(),
            ),
            VerticalDivider(width: 1, thickness: 1, color: colors.border),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: navigationShell.currentIndex,
        onDestinationSelected: _onSelectTab,
      ),
    );
  }
}
