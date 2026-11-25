import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../models/questionnaire.dart';

const questionnairesEndpoint = '/questionnaires';

class QuestionnaireQuery {
  const QuestionnaireQuery({
    required this.electionCycleId,
    required this.type,
    required this.resultSource,
    required this.locationId,
  });

  final int electionCycleId;
  final String type;
  final String resultSource;
  final int locationId;

  Map<String, dynamic> toQueryParameters() => {
    'election_cycle_id': electionCycleId,
    'type': type,
    'result_source': resultSource,
    if (resultSource == 'registration_area') 'registration_area_id': locationId,
    if (resultSource == 'polling_unit') 'polling_unit_id': locationId,
  };

  @override
  bool operator ==(Object other) {
    return other is QuestionnaireQuery &&
        other.electionCycleId == electionCycleId &&
        other.type == type &&
        other.resultSource == resultSource &&
        other.locationId == locationId;
  }

  @override
  int get hashCode =>
      Object.hash(electionCycleId, type, resultSource, locationId);
}

class QuestionnaireRepository {
  QuestionnaireRepository(this._client);

  final DioClient _client;

  Future<Questionnaire> fetch(QuestionnaireQuery query) async {
    try {
      final response = await _client.dio.get(
        questionnairesEndpoint,
        queryParameters: query.toQueryParameters(),
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {'Accept': 'application/json'},
        ),
      );
      final body = response.data;
      final data = body is Map && body['data'] is Map
          ? Map<String, dynamic>.from(body['data'] as Map)
          : <String, dynamic>{};
      final meta = body is Map && body['meta'] is Map
          ? Map<String, dynamic>.from(body['meta'] as Map)
          : null;
      return Questionnaire.fromJson(data, meta: meta);
    } on DioException catch (error) {
      final original = error.error;
      if (original is ApiException) throw original;
      throw ApiException(
        'Unable to fetch the assigned questionnaire.',
        statusCode: error.response?.statusCode,
      );
    }
  }
}
