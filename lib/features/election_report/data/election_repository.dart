import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/hive_service.dart';
import '../models/app_election.dart';

class ElectionRepository {
  ElectionRepository(this._client);

  final DioClient _client;

  Future<List<AppElection>> elections() async {
    try {
      final response = await _client.dio.get('/elections');
      final elections = _parseElections(response.data);
      await HiveService.saveElections(elections);
      return elections;
    } on DioException catch (error) {
      final cachedElections = HiveService.elections();
      if (cachedElections.isNotEmpty) return cachedElections;
      throw _electionException(error);
    }
  }

  ApiException _electionException(DioException error) {
    final original = error.error;
    if (original is ApiException) return original;
    return ApiException(
      'Unable to fetch elections.',
      statusCode: error.response?.statusCode,
    );
  }

  List<AppElection> _parseElections(dynamic body) {
    final items = body is Map ? body['data'] : body;
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((item) => AppElection.fromJson(Map<String, dynamic>.from(item)))
        .where((election) => election.id != 0 && election.name.isNotEmpty)
        .toList();
  }
}
