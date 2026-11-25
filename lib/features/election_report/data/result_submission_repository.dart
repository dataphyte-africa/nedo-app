import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/hive_service.dart';
import '../models/result_submission.dart';

const resultHistoryEndpoint = '/results';

Map<String, dynamic> resultHistoryQueryParameters({
  int? electionCycleId,
  int page = 1,
  int perPage = 20,
  String? search,
}) {
  final parameters = <String, dynamic>{
    'page': page,
    'per_page': perPage,
    if (electionCycleId != null) 'election_cycle_id': electionCycleId,
  };
  final normalizedSearch = search?.trim();
  if (normalizedSearch != null && normalizedSearch.isNotEmpty) {
    parameters['search'] = normalizedSearch;
  }
  return parameters;
}

class ResultSubmissionRepository {
  ResultSubmissionRepository(this._client);

  final DioClient _client;

  Future<List<ResultSubmission>> submissions({
    required String userId,
    int? electionCycleId,
    int page = 1,
    int perPage = 20,
    String? search,
  }) async {
    try {
      final response = await _client.dio.get(
        resultHistoryEndpoint,
        queryParameters: resultHistoryQueryParameters(
          electionCycleId: electionCycleId,
          page: page,
          perPage: perPage,
          search: search,
        ),
        options: Options(contentType: Headers.jsonContentType),
      );
      final items = _extractList(response.data)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      await HiveService.saveUserList('result_list', userId, items);
      return _parse(items);
    } on DioException {
      final cached = HiveService.userList('result_list', userId);
      if (cached != null) return _parse(cached);
      rethrow;
    }
  }

  List<ResultSubmission> _parse(List<Map<String, dynamic>> items) =>
      items.map(ResultSubmission.fromJson).toList();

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
