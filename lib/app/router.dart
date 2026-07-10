import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/storage/shared_prefs_service.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/auth/screens/unlock_screen.dart';
import '../features/election_report/models/result_submission.dart';
import '../features/election_report/screens/election_report_detail_screen.dart';
import '../features/election_report/screens/election_report_list_screen.dart';
import '../features/election_report/screens/election_report_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/incident/models/incident_submission.dart';
import '../features/incident/screens/incident_detail_screen.dart';
import '../features/incident/screens/incident_list_screen.dart';
import '../features/incident/screens/incident_report_screen.dart';
import '../features/profile/screens/profile_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/unlock', builder: (_, __) => const UnlockScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/incident',
                builder: (_, __) => const IncidentListScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (_, __) => const IncidentReportScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => IncidentDetailScreen(
                      submission: state.extra is IncidentSubmission
                          ? state.extra as IncidentSubmission
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/election-report',
                builder: (_, __) => const ElectionReportListScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (_, __) => const ElectionReportScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => ElectionReportDetailScreen(
                      submission: state.extra is ResultSubmission
                          ? state.extra as ResultSubmission
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, __) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    redirect: (context, state) {
      final publicPaths = {'/splash', '/login', '/register', '/unlock'};
      final loggedIn = SharedPrefsService.isLoggedIn;
      if (!loggedIn && !publicPaths.contains(state.matchedLocation)) {
        return '/login';
      }
      return null;
    },
  );
});

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: shell.currentIndex,
        onTap: (index) => shell.goBranch(index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.report_rounded),
            label: 'Incident',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.how_to_vote_rounded),
            label: 'Result',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
