import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/incident_category_repository.dart';
import '../models/incident_category.dart';

final incidentCategoryRepositoryProvider = Provider(
  (ref) => IncidentCategoryRepository(ref.watch(dioClientProvider)),
);

final incidentCategoriesProvider = FutureProvider<List<IncidentCategory>>((
  ref,
) {
  return ref.watch(incidentCategoryRepositoryProvider).categories();
});
