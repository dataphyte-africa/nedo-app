import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/hive_service.dart';
import '../models/incident_submission.dart';

const incidentHistoryEndpoint = '/incidents';
const incidentHistoryFormType = 'election_incident';
const updateHistoryEndpoint = '/updates';
const updateHistoryFormType = 'election_update';

Map<String, dynamic> incidentHistoryQueryParameters({
  int? electionCycleId,
  String? search,
  String? resultSource,
  int page = 1,
  int perPage = 20,
}) {
  return {
    if (electionCycleId != null) 'election_cycle_id': electionCycleId,
    if (resultSource != null && resultSource.trim().isNotEmpty)
      'result_source': resultSource,
    if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    'page': page,
    'per_page': perPage,
  };
}

Map<String, dynamic> updateHistoryQueryParameters({
  int? electionCycleId,
  String? type,
  String? search,
  int page = 1,
  int perPage = 20,
}) {
  return {
    if (electionCycleId != null) 'election_cycle_id': electionCycleId,
    if (type != null && type.trim().isNotEmpty) 'type': type.trim(),
    if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    'per_page': perPage,
    'page': page,
  };
}

class IncidentSubmissionRepository {
  IncidentSubmissionRepository(this._client);

  final DioClient _client;

  Future<List<IncidentSubmission>> submissions({
    required String userId,
    required String formType,
    int? electionCycleId,
    String? type,
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    final isIncidentHistory = formType == incidentHistoryFormType;
    final isUpdateHistory = formType == updateHistoryFormType;
    final endpoint = isIncidentHistory
        ? incidentHistoryEndpoint
        : isUpdateHistory
        ? updateHistoryEndpoint
        : 'submissions';
    final queryParameters = isIncidentHistory
        ? incidentHistoryQueryParameters(
            electionCycleId: electionCycleId,
            search: search,
            page: page,
            perPage: perPage,
          )
        : isUpdateHistory
        ? updateHistoryQueryParameters(
            electionCycleId: electionCycleId,
            type: type,
            search: search,
            page: page,
            perPage: perPage,
          )
        : {'form_type': formType, 'per_page': perPage};
    try {
      final response = await _client.dio.get(
        endpoint,
        queryParameters: queryParameters,
        options: Options(contentType: Headers.jsonContentType),
      );
      final items = _extractList(response.data)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      await HiveService.saveUserList(
        _cacheKey(
          formType,
          electionCycleId: electionCycleId,
          type: type,
          search: search,
          page: page,
        ),
        userId,
        items,
      );
      return _parse(items);
    } on DioException {
      final cached = HiveService.userList(
        _cacheKey(
          formType,
          electionCycleId: electionCycleId,
          type: type,
          search: search,
          page: page,
        ),
        userId,
      );
      if (cached != null) return _parse(cached);
      rethrow;
    }
  }

  String _cacheKey(
    String formType, {
    int? electionCycleId,
    String? type,
    String? search,
    int page = 1,
  }) {
    final normalizedSearch = search?.trim().toLowerCase() ?? '';
    final normalizedType = type?.trim().toLowerCase() ?? '';
    return 'report_list_${formType}_${electionCycleId ?? 'all'}_${normalizedType}_${page}_$normalizedSearch';
  }

  List<IncidentSubmission> _parse(List<Map<String, dynamic>> items) =>
      items.map(IncidentSubmission.fromJson).toList();

  List<dynamic> _extractList(Object? data) {
    if (data is List) return data;
    if (data is! Map) return const [];
    final map = Map<String, dynamic>.from(data);
    final nestedData = map['data'];
    if (nestedData is List) return nestedData;
    if (nestedData is Map && nestedData['data'] is List) {
      return List<dynamic>.from(nestedData['data'] as List);
    }
    if (map['submissions'] is List) {
      return List<dynamic>.from(map['submissions'] as List);
    }
    return const [];
  }
}
