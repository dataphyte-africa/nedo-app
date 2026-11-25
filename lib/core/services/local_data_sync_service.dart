import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/providers/location_provider.dart';
import '../../features/election_report/providers/election_provider.dart';
import '../../features/election_report/providers/submission_provider.dart';
import '../../features/home/providers/dashboard_provider.dart';
import '../../features/incident/providers/incident_category_provider.dart';
import '../../features/incident/providers/incident_submission_provider.dart';

final localDataSyncServiceProvider = Provider<LocalDataSyncService>((ref) {
  final service = LocalDataSyncService(ref);
  ref.listen<AuthState>(
    authControllerProvider,
    service.onAuthChanged,
    fireImmediately: true,
  );
  ref.onDispose(service.dispose);
  return service;
});

class LocalDataSyncService {
  LocalDataSyncService(this._ref);

  static const interval = Duration(hours: 1);

  final Ref _ref;
  Timer? _timer;
  Future<void>? _activeSync;

  void onAuthChanged(AuthState? previous, AuthState next) {
    if (!next.isLoggedIn) {
      _timer?.cancel();
      _timer = null;
      return;
    }

    final isNewSession = previous?.user?.id != next.user?.id;
    if (isNewSession) _syncSilently();
    _timer ??= Timer.periodic(interval, (_) => _syncSilently());
  }

  Future<void> syncNow() {
    return _activeSync ??= _performSync().whenComplete(
      () => _activeSync = null,
    );
  }

  Future<void> resyncNow() async {
    final activeSync = _activeSync;
    if (activeSync != null) {
      try {
        await activeSync;
      } catch (_) {
        // Retry all datasets below using the latest saved profile location.
      }
    }
    await syncNow();
  }

  Future<void> _performSync() async {
    Object? firstError;
    StackTrace? firstStackTrace;

    try {
      await _ref.read(authControllerProvider.notifier).refreshProfile();
    } catch (error, stackTrace) {
      firstError = error;
      firstStackTrace = stackTrace;
    }

    final lgaId = int.tryParse(
      _ref.read(authControllerProvider).user?.lgaId ?? '',
    );
    final stateId = int.tryParse(
      _ref.read(authControllerProvider).user?.stateId ?? '',
    );
    try {
      await Future.wait([
        _ref.refresh(statesProvider.future),
        if (stateId != null) _ref.refresh(lgasProvider(stateId).future),
        _ref.refresh(electionsProvider.future),
        _ref.refresh(incidentCategoriesProvider(electionUpdateFormType).future),
        _ref.refresh(
          incidentCategoriesProvider(electionIncidentFormType).future,
        ),
        _ref.refresh(
          incidentSubmissionsProvider(
            const IncidentSubmissionQuery(formType: electionUpdateFormType),
          ).future,
        ),
        _ref.refresh(
          incidentSubmissionsProvider(
            const IncidentSubmissionQuery(formType: electionIncidentFormType),
          ).future,
        ),
        _ref.refresh(resultSubmissionsProvider.future),
        _ref.refresh(dashboardProvider.future),
        if (lgaId != null)
          _ref.refresh(registrationAreasProvider(lgaId).future),
        if (lgaId != null) _ref.refresh(pollingUnitsProvider(lgaId).future),
      ]);
    } catch (error, stackTrace) {
      firstError ??= error;
      firstStackTrace ??= stackTrace;
    }

    if (firstError != null) {
      Error.throwWithStackTrace(firstError, firstStackTrace!);
    }
  }

  void _syncSilently() {
    unawaited(syncNow().catchError((_) {}));
  }

  void dispose() {
    _timer?.cancel();
  }
}
