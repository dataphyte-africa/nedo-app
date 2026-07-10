import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/dashboard_repository.dart';
import '../models/dashboard_data.dart';

final dashboardRepositoryProvider = Provider(
  (ref) => DashboardRepository(ref.watch(dioClientProvider)),
);

final dashboardProvider = FutureProvider<DashboardData>((ref) {
  return ref.watch(dashboardRepositoryProvider).dashboard();
});
