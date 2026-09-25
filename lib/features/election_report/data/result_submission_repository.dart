import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/hive_service.dart';
import '../models/result_submission.dart';

class ResultSubmissionRepository {
  ResultSubmissionRepository(this._client);

  final DioClient _client;

  Future<List<ResultSubmission>> submissions({
    required String userId,
    int perPage = 20,
  }) async {
    try {
      final response = await _client.dio.get(
        'submissions',
        queryParameters: {'form_type': 'election_result', 'per_page': perPage},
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
