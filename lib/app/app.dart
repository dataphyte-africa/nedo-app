import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/services/local_data_sync_service.dart';
import '../core/widgets/environment_banner.dart';
import '../core/widgets/startup_permission_gate.dart';
import '../core/widgets/offline_banner.dart';
import '../features/auth/providers/auth_provider.dart';
import 'router.dart';
import 'theme.dart';

class ElectionContributorApp extends ConsumerWidget {
  const ElectionContributorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(localDataSyncServiceProvider);
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (previous?.isLoggedIn == true && !next.isLoggedIn) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final routerContext = rootNavigatorKey.currentContext;
          if (routerContext != null) routerContext.go('/login');
        });
      }

      // Profile data is refreshed immediately after login. If that canonical
      // response says onboarding is still required, move the user into the
      // mandatory profile setup even when the initial login response allowed
      // the first navigation to reach Home.
      if (next.isLoggedIn && next.user?.onboardingRequired == true) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final routerContext = rootNavigatorKey.currentContext;
          if (routerContext != null) {
            routerContext.go('/profile/edit?onboarding=1');
          }
        });
      }
    });
    final router = ref.watch(routerProvider);

    return ScreenUtilInit(
      designSize: const Size(428, 926),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'NEDO',
          locale: const Locale('en', 'GB'),
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          routerConfig: router,
          builder: (context, child) {
            final content = child ?? const SizedBox.shrink();
            final isSplash =
                router.routeInformationProvider.value.uri.path == '/splash';

            if (isSplash) return content;

            return StartupPermissionGate(
              navigatorKey: rootNavigatorKey,
              child: EnvironmentBanner(child: OfflineBanner(child: content)),
            );
          },
        );
      },
    );
  }
}
