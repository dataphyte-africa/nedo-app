import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/election_report/models/offline_submission.dart';
import '../../features/election_report/providers/submission_provider.dart';
import '../../features/home/providers/dashboard_provider.dart';
import '../../features/incident/providers/incident_submission_provider.dart';
import '../storage/hive_service.dart';

final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService(ref);
  ref.onDispose(service.dispose);
  return service;
});

class SyncService {
  SyncService(this._ref) {
    _subscription = Connectivity().onConnectivityChanged.listen((result) {
      if (result.contains(ConnectivityResult.none)) {
        _retryTimer?.cancel();
      } else {
        _retryAttempt = 0;
        _scheduleSync(const Duration(seconds: 3));
      }
    });
  }

  final Ref _ref;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Future<void>? _activeSync;
  Timer? _retryTimer;
  int _retryAttempt = 0;

  Future<void> syncPending() {
    final activeSync = _activeSync;
    if (activeSync != null) return activeSync;
    final sync = _syncPending();
    _activeSync = sync.whenComplete(() => _activeSync = null);
    return _activeSync!;
  }

  Future<void> _syncPending() async {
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
    var hadFailure = false;

    for (final submission in pending) {
      await controller.mark(submission.id, SubmissionStatus.syncing);
      try {
        await repository.submitOffline(submission);
        final draftKey = submission.payload['_draft_key']?.toString();
        if (draftKey != null && draftKey.isNotEmpty) {
          await HiveService.drafts.delete(draftKey);
        }
        await controller.delete(submission.id);
        await _deleteSyncedRecordedAudio(submission);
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
        hadFailure = true;
        await controller.mark(
          submission.id,
          SubmissionStatus.failed,
          error: error.toString(),
        );
      }
    }

    if (hadFailure && _retryAttempt < 3) {
      _scheduleSync();
    } else if (!hadFailure) {
      _retryAttempt = 0;
      _retryTimer?.cancel();
    }
  }

  void _scheduleSync([Duration? delay]) {
    _retryTimer?.cancel();
    _retryTimer = Timer(delay ?? _nextRetryDelay(), () async {
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity.contains(ConnectivityResult.none)) return;
      unawaited(syncPending().catchError((_) {}));
    });
  }

  Duration _nextRetryDelay() {
    const delays = [
      Duration(seconds: 5),
      Duration(seconds: 10),
      Duration(seconds: 20),
    ];
    final index = _retryAttempt.clamp(0, delays.length - 1);
    _retryAttempt += 1;
    return delays[index];
  }

  Future<void> _deleteSyncedRecordedAudio(OfflineSubmission submission) async {
    if (submission.type != SubmissionType.incident) return;
    final path = submission.payload['_recorded_audio_path']?.toString();
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // A completed submission must not be retried because local cleanup failed.
    }
  }

  void dispose() {
    _retryTimer?.cancel();
    _subscription?.cancel();
  }
}
