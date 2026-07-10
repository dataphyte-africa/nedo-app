import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/election_report/models/offline_submission.dart';
import '../../features/election_report/providers/submission_provider.dart';

final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService(ref);
  ref.onDispose(service.dispose);
  return service;
});

class SyncService {
  SyncService(this._ref) {
    _subscription = Connectivity().onConnectivityChanged.listen((result) {
      if (!result.contains(ConnectivityResult.none)) {
        syncPending();
      }
    });
  }

  final Ref _ref;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Future<void> syncPending() async {
    final controller = _ref.read(submissionsProvider.notifier);
    final repository = _ref.read(submissionRepositoryProvider);
    final pending = _ref
        .read(submissionsProvider)
        .where(
          (item) =>
              item.status == SubmissionStatus.offline ||
              item.status == SubmissionStatus.failed,
        )
        .toList();

    for (final submission in pending) {
      await controller.mark(submission.id, SubmissionStatus.syncing);
      try {
        await repository.submitOffline(submission);
        await controller.delete(submission.id);
      } catch (error) {
        await controller.mark(
          submission.id,
          SubmissionStatus.failed,
          error: error.toString(),
        );
      }
    }
  }

  void dispose() => _subscription?.cancel();
}
