import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/hive_service.dart';
import '../models/app_election.dart';

const electionCyclesEndpoint = '/cycles';
const electionsEndpoint = '/elections';

class ElectionRepository {
  ElectionRepository(this._client);

  final DioClient _client;

  Future<List<AppElection>> cycles() async {
    try {
      final response = await _client.dio.get(
        electionCyclesEndpoint,
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {'Accept': 'application/json'},
        ),
      );
      final cycles = _parseElections(response.data);
      await HiveService.saveElections(cycles);
      return cycles;
    } on DioException catch (error) {
      final cachedElections = HiveService.elections();
      if (cachedElections.isNotEmpty) return cachedElections;
      throw _electionException(error);
    }
  }

  Future<List<AppElection>> assignedElections({int? electionCycleId}) async {
    try {
      final response = await _client.dio.get(
        electionsEndpoint,
        queryParameters: electionCycleId == null
            ? null
            : {'election_cycle_id': electionCycleId},
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {'Accept': 'application/json'},
        ),
      );
      final elections = _parseElections(response.data);
      if (electionCycleId != null) {
        await HiveService.saveAssignedElections(electionCycleId, elections);
      }
      return elections;
    } on DioException catch (error) {
      if (electionCycleId != null) {
        final cachedElections = HiveService.assignedElections(electionCycleId);
        if (cachedElections.isNotEmpty) return cachedElections;
      }
      throw _assignedElectionException(error);
    }
  }

  ApiException _electionException(DioException error) {
    final original = error.error;
    if (original is ApiException) return original;
    return ApiException(
      'Unable to fetch election cycles.',
      statusCode: error.response?.statusCode,
    );
  }

  ApiException _assignedElectionException(DioException error) {
    final original = error.error;
    if (original is ApiException) return original;
    return ApiException(
      'Unable to fetch assigned elections.',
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
