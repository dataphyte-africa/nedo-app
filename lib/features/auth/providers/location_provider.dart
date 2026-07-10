import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/location_option.dart';
import '../../../core/models/polling_unit.dart';
import '../../../core/services/location_service.dart';
import 'auth_provider.dart';

final locationServiceProvider = Provider((ref) {
  return LocationService(ref.watch(dioClientProvider));
});

final statesProvider = FutureProvider<List<LocationOption>>((ref) {
  return ref.watch(locationServiceProvider).states();
});

final lgasProvider = FutureProvider.family<List<LocationOption>, int?>((
  ref,
  stateId,
) {
  if (stateId == null) return const [];
  return ref.watch(locationServiceProvider).lgas(stateId);
});

final registrationAreasProvider =
    FutureProvider.family<List<LocationOption>, int?>((ref, lgaId) {
      if (lgaId == null) return const [];
      return ref.watch(locationServiceProvider).registrationAreas(lgaId);
    });

final pollingUnitsProvider = FutureProvider.family<List<PollingUnit>, int?>((
  ref,
  lgaId,
) {
  if (lgaId == null) return const [];
  return ref.watch(locationServiceProvider).pollingUnits(lgaId);
});
