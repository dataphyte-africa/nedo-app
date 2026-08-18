import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/hive_service.dart';
import '../models/incident_submission.dart';

class IncidentSubmissionRepository {
  IncidentSubmissionRepository(this._client);

  final DioClient _client;

  Future<List<IncidentSubmission>> submissions({
    required String userId,
    int perPage = 20,
  }) async {
    try {
      final response = await _client.dio.get(
        '/submissions',
        data: {'form_type': 'incident_report', 'per_page': perPage},
        options: Options(contentType: Headers.jsonContentType),
      );
      final items = _extractList(response.data)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      await HiveService.saveUserList('report_list', userId, items);
      return _parse(items);
    } on DioException {
      final cached = HiveService.userList('report_list', userId);
      if (cached != null) return _parse(cached);
      rethrow;
    }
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
