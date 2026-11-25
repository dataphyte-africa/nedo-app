import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/storage/shared_prefs_service.dart';
import '../core/widgets/exit_app_scope.dart';
import 'widgets/app_navigation_bar.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/forgot_password_screen.dart';
import '../features/auth/screens/reset_password_screen.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/auth/screens/unlock_screen.dart';
import '../features/election_report/models/result_submission.dart';
import '../features/election_report/screens/election_report_detail_screen.dart';
import '../features/election_report/screens/election_report_list_screen.dart';
import '../features/election_report/screens/election_report_screen.dart';
import '../features/election_report/screens/offline_submission_detail_screen.dart';
import '../features/election_report/models/offline_submission.dart';
import '../features/election_update/screens/election_update_flow_screen.dart';
import '../features/election_update/screens/election_update_detail_screen.dart';
import '../features/election_update/screens/updates_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/incident/models/incident_submission.dart';
import '../features/incident/providers/incident_submission_provider.dart';
import '../features/incident/screens/incident_detail_screen.dart';
import '../features/incident/screens/incident_report_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/profile/screens/account_details_screen.dart';
import '../features/profile/screens/edit_profile_screen.dart';
import '../features/profile/models/coordinator_observer.dart';
import '../features/profile/screens/state_coordination_screen.dart';
import '../features/profile/screens/observer_details_screen.dart';
import '../features/profile/screens/state_observers_screen.dart';
import '../features/profile/screens/update_password_screen.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) => const ExitAppScope(child: SplashScreen()),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const ExitAppScope(child: LoginScreen()),
      ),
      GoRoute(
        path: '/password/forgot',
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/password/reset',
        builder: (_, state) => ResetPasswordScreen(
          initialEmail: state.uri.queryParameters['email'] ?? '',
        ),
      ),
      GoRoute(
        path: '/unlock',
        builder: (_, __) => const ExitAppScope(child: UnlockScreen()),
      ),
      GoRoute(
        path: '/election-update/new',
        builder: (_, state) => ElectionUpdateFlowScreen(
          flowType: state.uri.queryParameters['type'] ?? 'pre_election',
        ),
      ),
      GoRoute(
        path: '/profile/account-details',
        builder: (_, __) => const AccountDetailsScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => ExitAppScope(
          child: AppShell(shell: shell, location: state.matchedLocation),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/updates',
                builder: (_, __) => const UpdatesScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => ElectionUpdateDetailScreen(
                      submission: state.extra is IncidentSubmission
                          ? state.extra as IncidentSubmission
                          : null,
                    ),
                  ),
                  GoRoute(
                    path: 'offline/:id',
                    builder: (_, state) => OfflineSubmissionDetailScreen(
                      submissionId: state.pathParameters['id'] ?? '',
                      fallbackSubmission: state.extra is OfflineSubmission
                          ? state.extra as OfflineSubmission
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
                    builder: (_, state) => ElectionReportScreen(
                      offlineSubmissionId: state.uri.queryParameters['edit'],
                    ),
                  ),
                  GoRoute(
                    path: 'offline/:id',
                    builder: (_, state) => OfflineSubmissionDetailScreen(
                      submissionId: state.pathParameters['id'] ?? '',
                      fallbackSubmission: state.extra is OfflineSubmission
                          ? state.extra as OfflineSubmission
                          : null,
                    ),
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
                path: '/incident',
                builder: (_, __) =>
                    const UpdatesScreen(formType: electionIncidentFormType),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (_, state) => IncidentReportScreen(
                      offlineSubmissionId: state.uri.queryParameters['edit'],
                      reportType: normalizeElectionReportFormType(
                        state.uri.queryParameters['type'],
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'offline/:id',
                    builder: (_, state) => OfflineSubmissionDetailScreen(
                      submissionId: state.pathParameters['id'] ?? '',
                      fallbackSubmission: state.extra is OfflineSubmission
                          ? state.extra as OfflineSubmission
                          : null,
                    ),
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
                path: '/profile',
                builder: (_, __) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, state) {
                      final isOnboarding =
                          state.uri.queryParameters['onboarding'] == '1';
                      return EditProfileScreen(
                        isOnboarding: isOnboarding,
                        resolveLocationOnOpen: isOnboarding,
                      );
                    },
                  ),
                  GoRoute(
                    path: 'password',
                    builder: (_, __) => const UpdatePasswordScreen(),
                  ),
                  GoRoute(
                    path: 'state-coordination',
                    builder: (_, __) => const StateCoordinationScreen(),
                    routes: [
                      GoRoute(
                        path: 'observers',
                        builder: (_, __) => const StateObserversScreen(),
                        routes: [
                          GoRoute(
                            path: ':id',
                            builder: (_, state) => ObserverDetailsScreen(
                              observerIndex:
                                  int.tryParse(
                                    state.pathParameters['id'] ?? '',
                                  ) ??
                                  0,
                              observer: state.extra is CoordinatorObserver
                                  ? state.extra as CoordinatorObserver
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    redirect: (context, state) {
      final publicPaths = {
        '/splash',
        '/login',
        '/unlock',
        '/password/forgot',
        '/password/reset',
      };
      final loggedIn = SharedPrefsService.isLoggedIn;
      if (!loggedIn && !publicPaths.contains(state.matchedLocation)) {
        return '/login';
      }
      final user = SharedPrefsService.user;
      final locationSetupExemptPaths = {
        '/splash',
        '/unlock',
        '/login',
        '/password/forgot',
        '/password/reset',
        '/profile/edit',
      };
      if (loggedIn &&
          user?.onboardingRequired == true &&
          !locationSetupExemptPaths.contains(state.matchedLocation)) {
        return '/profile/edit?onboarding=1';
      }
      return null;
    },
  );
});

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell, required this.location});
  final StatefulNavigationShell shell;
  final String location;

  @override
  Widget build(BuildContext context) {
    final isFullScreenFlow =
        location.endsWith('/new') ||
        location == '/profile/edit' ||
        location == '/profile/password' ||
        location == '/profile/state-coordination' ||
        location.startsWith('/profile/state-coordination/observers');

    return Scaffold(
      body: shell,
      bottomNavigationBar: isFullScreenFlow
          ? null
          : AppNavigationBar(
              currentIndex: shell.currentIndex,
              onSelected: (index) =>
                  shell.goBranch(index, initialLocation: index == 4),
              imageUrl: SharedPrefsService.user?.profileImageUrl,
            ),
    );
  }
}
