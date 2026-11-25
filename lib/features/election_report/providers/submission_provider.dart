import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/hive_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/dashboard_provider.dart';
import '../../incident/providers/incident_submission_provider.dart';
import '../data/result_submission_repository.dart';
import '../data/submission_repository.dart';
import '../models/offline_submission.dart';
import '../models/result_submission.dart';
import 'election_provider.dart';

final submissionRepositoryProvider = Provider(
  (ref) => SubmissionRepository(ref.watch(dioClientProvider)),
);

final resultSubmissionRepositoryProvider = Provider(
  (ref) => ResultSubmissionRepository(ref.watch(dioClientProvider)),
);

final resultSubmissionsProvider = FutureProvider<List<ResultSubmission>>((
  ref,
) async {
  final userId = ref.watch(
    authControllerProvider.select((state) => state.user?.id ?? ''),
  );
  final cycles = await ref.watch(electionsProvider.future);
  final firstOpenCycle = cycles.where((cycle) => cycle.isOpen).firstOrNull;
  return ref
      .watch(resultSubmissionRepositoryProvider)
      .submissions(userId: userId, electionCycleId: firstOpenCycle?.id);
});

final submissionsProvider =
    StateNotifierProvider<SubmissionsController, List<OfflineSubmission>>((
      ref,
    ) {
      final controller = SubmissionsController(ref);
      ref.listen(authControllerProvider, (_, __) => controller.refresh());
      return controller;
    });

class SubmissionsController extends StateNotifier<List<OfflineSubmission>> {
  SubmissionsController(this._ref) : super(const []) {
    refresh();
  }

  final Ref _ref;

  Future<void> saveOffline(OfflineSubmission submission) async {
    await HiveService.submissions.put(submission.id, submission);
    refresh();
  }

  Future<void> updateOffline({
    required String id,
    required Map<String, dynamic> payload,
    required List<String> mediaPaths,
  }) async {
    final submission = HiveService.submissions.get(id);
    if (submission == null) {
      throw StateError('This offline submission is no longer available.');
    }
    if (submission.status == SubmissionStatus.syncing) {
      throw StateError('This submission is currently syncing.');
    }
    await HiveService.submissions.put(
      id,
      submission.copyWithLocalEdits(payload: payload, mediaPaths: mediaPaths),
    );
    refresh();
  }

  Future<void> mark(String id, SubmissionStatus status, {String? error}) async {
    final submission = HiveService.submissions.get(id);
    if (submission == null) return;
    submission.status = status;
    submission.errorMessage = error;
    if (status == SubmissionStatus.failed && error != null) {
      submission.failureHistory.add(
        '${DateTime.now().toIso8601String()}|$error',
      );
    }
    await submission.save();
    refresh();
  }

  Future<void> retry(String id) async {
    final submission = HiveService.submissions.get(id);
    if (submission == null) return;
    await mark(id, SubmissionStatus.syncing);
    try {
      await _ref.read(submissionRepositoryProvider).submitOffline(submission);
      final draftKey = submission.payload['_draft_key']?.toString();
      if (draftKey != null && draftKey.isNotEmpty) {
        await HiveService.drafts.delete(draftKey);
      }
      await delete(id);
      _ref.invalidate(dashboardProvider);
      if (submission.type == SubmissionType.electionReport) {
        _ref.invalidate(resultSubmissionsProvider);
      } else {
        final formType =
            submission.payload['form_type']?.toString() ??
            electionUpdateFormType;
        _ref.invalidate(
          incidentSubmissionsProvider(
            IncidentSubmissionQuery(formType: formType),
          ),
        );
      }
    } catch (error) {
      await mark(id, SubmissionStatus.failed, error: error.toString());
      rethrow;
    }
  }

  Future<void> delete(String id) async {
    await HiveService.submissions.delete(id);
    refresh();
  }

  void refresh() {
    final currentUserId = _ref.read(authControllerProvider).user?.id;
    final values =
        HiveService.submissions.values
            .toList()
            .where((item) => item.userId == currentUserId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = values;
  }
}
