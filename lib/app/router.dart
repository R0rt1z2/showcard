import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/discovery/presentation/discover_screen.dart';
import '../features/editor/presentation/editor_screen.dart';
import '../features/discovery/presentation/discovery_search_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/import/presentation/import_preview_screen.dart';
import '../features/projects/presentation/library_screen.dart';
import '../features/projects/presentation/project_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/templates/presentation/templates_screen.dart';
import 'app_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'templates',
                    builder: (_, _) => const TemplatesScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/discover',
                builder: (_, _) => const DiscoverScreen(),
                routes: [
                  GoRoute(
                    path: ':category',
                    builder: (context, state) => DiscoverySearchScreen(
                      slug: state.pathParameters['category'] ?? 'movies',
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                builder: (_, _) => const LibraryScreen(),
                routes: [
                  GoRoute(
                    path: 'project/:id',
                    builder: (context, state) => ProjectScreen(
                      projectId: state.pathParameters['id'] ?? '',
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => EditorScreen(
                          projectId: state.pathParameters['id'] ?? '',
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
                path: '/settings',
                builder: (_, _) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/import',
        builder: (context, state) => ImportPreviewScreen(
          initialUrl: state.uri.queryParameters['url'] ?? '',
        ),
      ),
    ],
  );
});
