import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dev_track/features/backup/presentation/screens/backup_export_screen.dart';
import 'package:dev_track/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:dev_track/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:dev_track/features/developer_log/presentation/screens/activity_screen.dart';
import 'package:dev_track/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:dev_track/features/projects/presentation/screens/project_detail_screen.dart';
import 'package:dev_track/features/projects/presentation/screens/project_form_screen.dart';
import 'package:dev_track/features/projects/presentation/screens/projects_screen.dart';
import 'package:dev_track/features/reports/presentation/screens/reports_screen.dart';
import 'package:dev_track/features/search/presentation/screens/global_search_screen.dart';
import 'package:dev_track/features/settings/presentation/screens/settings_screen.dart';
import 'package:dev_track/features/shell/presentation/screens/main_shell_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/dashboard',
    routes: [
      GoRoute(
        path: '/search',
        name: 'global-search',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const GlobalSearchScreen(),
      ),
      GoRoute(
        path: '/calendar',
        name: 'calendar',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CalendarScreen(),
      ),
      GoRoute(
        path: '/backup',
        name: 'backup-export',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BackupExportScreen(),
      ),
      GoRoute(
        path: '/notes/new',
        name: 'note-new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => NoteEditorScreen(
          initialProjectId: state.uri.queryParameters['projectId'],
          allowProjectSelection:
              state.uri.queryParameters['selectProject'] == 'true',
        ),
      ),
      GoRoute(
        path: '/notes/:noteId',
        name: 'note-edit',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => NoteEditorScreen(
          noteId: state.pathParameters['noteId'],
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                name: 'dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/projects',
                name: 'projects',
                builder: (context, state) => const ProjectsScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'project-new',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const ProjectFormScreen(),
                  ),
                  GoRoute(
                    path: ':projectId',
                    name: 'project-detail',
                    builder: (context, state) => ProjectDetailScreen(
                      projectId: state.pathParameters['projectId']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        name: 'project-edit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => ProjectFormScreen(
                          projectId: state.pathParameters['projectId'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/activity',
                name: 'activity',
                builder: (context, state) => const ActivityScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reports',
                name: 'reports',
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                name: 'settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
