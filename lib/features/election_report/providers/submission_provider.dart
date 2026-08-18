import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/hive_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/result_submission_repository.dart';
import '../data/submission_repository.dart';
import '../models/offline_submission.dart';
import '../models/result_submission.dart';

final submissionRepositoryProvider = Provider(
  (ref) => SubmissionRepository(ref.watch(dioClientProvider)),
);

final resultSubmissionRepositoryProvider = Provider(
  (ref) => ResultSubmissionRepository(ref.watch(dioClientProvider)),
);

final resultSubmissionsProvider = FutureProvider<List<ResultSubmission>>((ref) {
  final userId = ref.watch(
    authControllerProvider.select((state) => state.user?.id ?? ''),
  );
  return ref
      .watch(resultSubmissionRepositoryProvider)
      .submissions(userId: userId);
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

  Future<void> mark(String id, SubmissionStatus status, {String? error}) async {
    final submission = HiveService.submissions.get(id);
    if (submission == null) return;
    submission.status = status;
    submission.errorMessage = error;
    await submission.save();
    refresh();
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
