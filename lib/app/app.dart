import 'package:flutter/material.dart';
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
    });
    return MaterialApp.router(
      title: 'NEDO',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => StartupPermissionGate(
        navigatorKey: rootNavigatorKey,
        child: EnvironmentBanner(
          child: OfflineBanner(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }
}
