import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../../election_report/models/result_submission.dart';
import '../../incident/models/incident_submission.dart';
import '../data/coordinator_observer_repository.dart';
import '../models/coordinator_observer.dart';
import '../models/coordinator_observer_history.dart';

@immutable
class CoordinatorObserverQuery {
  const CoordinatorObserverQuery({
    this.stateId,
    this.search = '',
    this.perPage = 20,
  });

  final int? stateId;
  final String search;
  final int perPage;

  @override
  bool operator ==(Object other) {
    return other is CoordinatorObserverQuery &&
        other.stateId == stateId &&
        other.search == search &&
        other.perPage == perPage;
  }

  @override
  int get hashCode => Object.hash(stateId, search, perPage);
}

@immutable
class CoordinatorObserverHistoryQuery {
  const CoordinatorObserverHistoryQuery({
    required this.observerId,
    this.type,
    this.search = '',
    this.page = 1,
    this.perPage = 20,
  });

  final int observerId;
  final String? type;
  final String search;
  final int page;
  final int perPage;

  @override
  bool operator ==(Object other) {
    return other is CoordinatorObserverHistoryQuery &&
        other.observerId == observerId &&
        other.type == type &&
        other.search == search &&
        other.page == page &&
        other.perPage == perPage;
  }

  @override
  int get hashCode => Object.hash(observerId, type, search, page, perPage);
}

final coordinatorObserverRepositoryProvider = Provider(
  (ref) => CoordinatorObserverRepository(ref.watch(dioClientProvider)),
);

final coordinatorObserversProvider = StateNotifierProvider.autoDispose
    .family<
      CoordinatorObserversController,
      AsyncValue<CoordinatorObserverPage>,
      CoordinatorObserverQuery
    >((ref, query) {
      return CoordinatorObserversController(
        repository: ref.watch(coordinatorObserverRepositoryProvider),
        query: query,
      );
    });

final coordinatorSummaryProvider = FutureProvider.autoDispose
    .family<CoordinatorSummary?, int?>((ref, stateId) {
      if (stateId == null || stateId <= 0) return null;
      return ref
          .watch(coordinatorObserverRepositoryProvider)
          .summary(stateId: stateId);
    });

final coordinatorObserverDetailsProvider = FutureProvider.autoDispose
    .family<CoordinatorObserver, int>(
      (ref, observerId) => ref
          .watch(coordinatorObserverRepositoryProvider)
          .observer(observerId: observerId),
    );

final coordinatorObserverUpdatesProvider =
    FutureProvider.family<
      CoordinatorObserverHistoryPage<IncidentSubmission>,
      CoordinatorObserverHistoryQuery
    >((ref, query) {
      return ref
          .watch(coordinatorObserverRepositoryProvider)
          .updates(
            observerId: query.observerId,
            type: query.type,
            search: query.search,
            page: query.page,
            perPage: query.perPage,
          );
    });

final coordinatorObserverIncidentsProvider =
    FutureProvider.family<
      CoordinatorObserverHistoryPage<IncidentSubmission>,
      CoordinatorObserverHistoryQuery
    >((ref, query) {
      return ref
          .watch(coordinatorObserverRepositoryProvider)
          .incidents(
            observerId: query.observerId,
            search: query.search,
            page: query.page,
            perPage: query.perPage,
          );
    });

final coordinatorObserverResultsProvider =
    FutureProvider.family<
      CoordinatorObserverHistoryPage<ResultSubmission>,
      CoordinatorObserverHistoryQuery
    >((ref, query) {
      return ref
          .watch(coordinatorObserverRepositoryProvider)
          .results(
            observerId: query.observerId,
            search: query.search,
            page: query.page,
            perPage: query.perPage,
          );
    });

class CoordinatorObserversController
    extends StateNotifier<AsyncValue<CoordinatorObserverPage>> {
  CoordinatorObserversController({
    required CoordinatorObserverRepository repository,
    required CoordinatorObserverQuery query,
  }) : _repository = repository,
       _query = query,
       super(const AsyncLoading()) {
    unawaited(_loadInitial());
  }

  final CoordinatorObserverRepository _repository;
  final CoordinatorObserverQuery _query;
  bool _loadingMore = false;

  bool get isLoadingMore => _loadingMore;

  Future<void> _loadInitial() async {
    try {
      final page = await _repository.observers(
        stateId: _query.stateId,
        search: _query.search,
        page: 1,
        perPage: _query.perPage,
      );
      if (mounted) state = AsyncData(page);
    } catch (error, stackTrace) {
      if (mounted) state = AsyncError(error, stackTrace);
    }
  }

  Future<void> loadNextPage() async {
    final current = state.valueOrNull;
    if (_loadingMore || current == null || !current.hasNextPage) return;

    _loadingMore = true;
    try {
      final next = await _repository.observers(
        stateId: _query.stateId,
        search: _query.search,
        page: current.currentPage + 1,
        perPage: _query.perPage,
      );
      if (mounted) state = AsyncData(current.append(next));
    } finally {
      _loadingMore = false;
    }
  }
}
