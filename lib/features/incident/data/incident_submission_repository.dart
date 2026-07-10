import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../models/incident_submission.dart';

class IncidentSubmissionRepository {
  IncidentSubmissionRepository(this._client);

  final DioClient _client;

  Future<List<IncidentSubmission>> submissions({int perPage = 20}) async {
    final response = await _client.dio.get(
      '/submissions',
      data: {'form_type': 'incident_report', 'per_page': perPage},
      options: Options(contentType: Headers.jsonContentType),
    );
    return _extractList(response.data)
        .whereType<Map>()
        .map(
          (item) =>
              IncidentSubmission.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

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
