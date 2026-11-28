import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../election_report/models/result_submission.dart';
import '../../incident/models/incident_submission.dart';
import '../models/coordinator_observer.dart';
import '../models/coordinator_observer_history.dart';

const coordinatorObserversEndpoint = '/coordinator/observers';
const coordinatorSummaryEndpoint = '/coordinator/summary';

String coordinatorObserverDetailEndpoint(int observerId) =>
    '$coordinatorObserversEndpoint/$observerId';

String coordinatorObserverHistoryEndpoint(int observerId, String resource) =>
    '$coordinatorObserversEndpoint/$observerId/$resource';

Map<String, dynamic> coordinatorObserverHistoryQueryParameters({
  String? type,
  String? search,
  int page = 1,
  int perPage = 20,
}) {
  final normalizedSearch = search?.trim() ?? '';
  return {
    if (type != null && type.trim().isNotEmpty) 'type': type.trim(),
    if (normalizedSearch.isNotEmpty) 'search': normalizedSearch,
    'per_page': perPage,
    'page': page,
  };
}

Map<String, dynamic> coordinatorObserversQueryParameters({
  int? stateId,
  String? search,
  int page = 1,
  int perPage = 20,
}) {
  final normalizedSearch = search?.trim() ?? '';
  return {
    if (stateId != null && stateId > 0) 'state_id': stateId,
    if (normalizedSearch.isNotEmpty) 'search': normalizedSearch,
    'per_page': perPage,
    'page': page,
  };
}

Map<String, dynamic> coordinatorSummaryQueryParameters({required int stateId}) {
  return {'state_id': stateId};
}

class CoordinatorObserverRepository {
  CoordinatorObserverRepository(this._client);

  final DioClient _client;

  Future<CoordinatorObserverPage> observers({
    int? stateId,
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await _client.dio.get(
      coordinatorObserversEndpoint,
      queryParameters: coordinatorObserversQueryParameters(
        stateId: stateId,
        search: search,
        page: page,
        perPage: perPage,
      ),
      options: Options(contentType: Headers.jsonContentType),
    );
    return CoordinatorObserverPage.fromJson(response.data);
  }

  Future<CoordinatorSummary> summary({required int stateId}) async {
    final response = await _client.dio.get(
      coordinatorSummaryEndpoint,
      queryParameters: coordinatorSummaryQueryParameters(stateId: stateId),
      options: Options(contentType: Headers.jsonContentType),
    );
    return CoordinatorSummary.fromJson(response.data);
  }

  Future<CoordinatorObserver> observer({required int observerId}) async {
    final response = await _client.dio.get(
      coordinatorObserverDetailEndpoint(observerId),
      options: Options(contentType: Headers.jsonContentType),
    );
    final root = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    final data = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : root;
    return CoordinatorObserver.fromJson(data);
  }

  Future<CoordinatorObserverHistoryPage<IncidentSubmission>> updates({
    required int observerId,
    String? type,
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await _client.dio.get(
      coordinatorObserverHistoryEndpoint(observerId, 'updates'),
      queryParameters: coordinatorObserverHistoryQueryParameters(
        type: type,
        search: search,
        page: page,
        perPage: perPage,
      ),
      options: Options(contentType: Headers.jsonContentType),
    );
    return _historyPage(response.data, IncidentSubmission.fromJson);
  }

  Future<CoordinatorObserverHistoryPage<IncidentSubmission>> incidents({
    required int observerId,
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await _client.dio.get(
      coordinatorObserverHistoryEndpoint(observerId, 'incidents'),
      queryParameters: coordinatorObserverHistoryQueryParameters(
        search: search,
        page: page,
        perPage: perPage,
      ),
      options: Options(contentType: Headers.jsonContentType),
    );
    return _historyPage(response.data, IncidentSubmission.fromJson);
  }

  Future<CoordinatorObserverHistoryPage<ResultSubmission>> results({
    required int observerId,
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await _client.dio.get(
      coordinatorObserverHistoryEndpoint(observerId, 'results'),
      queryParameters: coordinatorObserverHistoryQueryParameters(
        search: search,
        page: page,
        perPage: perPage,
      ),
      options: Options(contentType: Headers.jsonContentType),
    );
    return _historyPage(response.data, ResultSubmission.fromJson);
  }

  CoordinatorObserverHistoryPage<T> _historyPage<T>(
    Object? response,
    T Function(Map<String, dynamic>) parser,
  ) {
    final root = response is Map
        ? Map<String, dynamic>.from(response)
        : <String, dynamic>{};
    final items = root['data'] is List
        ? (root['data'] as List)
              .whereType<Map>()
              .map((item) => parser(Map<String, dynamic>.from(item)))
              .toList()
        : <T>[];
    final meta = root['meta'] is Map
        ? Map<String, dynamic>.from(root['meta'] as Map)
        : <String, dynamic>{};
    return CoordinatorObserverHistoryPage(
      items: items,
      currentPage: _intValue(meta['current_page']) ?? 1,
      lastPage: _intValue(meta['last_page']) ?? 1,
      total: _intValue(meta['total']) ?? items.length,
    );
  }

  int? _intValue(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}
