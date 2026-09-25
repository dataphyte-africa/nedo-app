import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/incident_submission_repository.dart';
import '../models/incident_submission.dart';

const electionUpdateFormType = 'election_update';
const electionIncidentFormType = 'election_incident';

String normalizeElectionReportFormType(Object? value) {
  return value?.toString() == electionIncidentFormType
      ? electionIncidentFormType
      : electionUpdateFormType;
}

final incidentSubmissionRepositoryProvider = Provider(
  (ref) => IncidentSubmissionRepository(ref.watch(dioClientProvider)),
);

final incidentSubmissionsProvider =
    FutureProvider.family<List<IncidentSubmission>, String>((ref, formType) {
      final userId = ref.watch(
        authControllerProvider.select((state) => state.user?.id ?? ''),
      );
      return ref
          .watch(incidentSubmissionRepositoryProvider)
          .submissions(userId: userId, formType: formType);
    });
