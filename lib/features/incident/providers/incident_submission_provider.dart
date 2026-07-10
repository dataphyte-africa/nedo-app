import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/incident_submission_repository.dart';
import '../models/incident_submission.dart';

final incidentSubmissionRepositoryProvider = Provider(
  (ref) => IncidentSubmissionRepository(ref.watch(dioClientProvider)),
);

final incidentSubmissionsProvider = FutureProvider<List<IncidentSubmission>>((
  ref,
) {
  return ref.watch(incidentSubmissionRepositoryProvider).submissions();
});
