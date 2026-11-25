import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/incident_submission_repository.dart';
import '../models/incident_submission.dart';
import '../../election_report/providers/election_provider.dart';

const electionUpdateFormType = 'election_update';
const electionIncidentFormType = 'election_incident';

String normalizeElectionReportFormType(Object? value) {
  return value?.toString() == electionIncidentFormType
      ? electionIncidentFormType
      : electionUpdateFormType;
}

@immutable
class IncidentSubmissionQuery {
  const IncidentSubmissionQuery({
    required this.formType,
    this.type,
    this.search = '',
    this.page = 1,
    this.perPage = 20,
  });

  final String formType;
  final String? type;
  final String search;
  final int page;
  final int perPage;

  @override
  bool operator ==(Object other) {
    return other is IncidentSubmissionQuery &&
        other.formType == formType &&
        other.type == type &&
        other.search == search &&
        other.page == page &&
        other.perPage == perPage;
  }

  @override
  int get hashCode => Object.hash(formType, type, search, page, perPage);
}

final incidentSubmissionRepositoryProvider = Provider(
  (ref) => IncidentSubmissionRepository(ref.watch(dioClientProvider)),
);

final incidentSubmissionsProvider =
    FutureProvider.family<List<IncidentSubmission>, IncidentSubmissionQuery>((
      ref,
      query,
    ) async {
      final userId = ref.watch(
        authControllerProvider.select((state) => state.user?.id ?? ''),
      );
      int? electionCycleId;
      if (query.formType == electionIncidentFormType ||
          query.formType == electionUpdateFormType) {
        final cycles = await ref.watch(electionsProvider.future);
        electionCycleId = cycles.where((cycle) => cycle.isOpen).firstOrNull?.id;
      }
      return ref
          .watch(incidentSubmissionRepositoryProvider)
          .submissions(
            userId: userId,
            formType: query.formType,
            electionCycleId: electionCycleId,
            type: query.type,
            search: query.search,
            page: query.page,
            perPage: query.perPage,
          );
    });
