import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/hive_service.dart';
import '../models/app_election.dart';
import '../models/party.dart';

class PartyRepository {
  PartyRepository(this._client);

  final DioClient _client;

  Future<void> predownloadForActiveElections(
    List<AppElection> elections,
  ) async {
    await Future.wait(
      elections.where((election) => election.isActive).map((election) async {
        try {
          await parties(election.electionId ?? election.id);
        } on ApiException {
          // A failed election must not prevent the remaining party lists from
          // being downloaded. The election-specific provider can retry later.
        }
      }),
    );
  }

  Future<List<Party>> parties(int electionId) async {
    try {
      final response = await _client.dio.get(
        '/elections/$electionId/parties',
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {'Accept': 'application/json'},
        ),
      );
      final parties = _parseParties(response.data);
      await HiveService.saveParties(electionId, parties);
      return parties;
    } on DioException catch (error) {
      final cachedParties = HiveService.parties(electionId);
      if (cachedParties.isNotEmpty) return cachedParties;
      throw _partyException(error);
    }
  }

  Future<List<Party>> cachedOrFetch(int electionId) async {
    final cachedParties = HiveService.parties(electionId);
    if (cachedParties.isNotEmpty) return cachedParties;
    return parties(electionId);
  }

  ApiException _partyException(DioException error) {
    final original = error.error;
    if (original is ApiException) return original;
    return ApiException(
      'Unable to fetch parties.',
      statusCode: error.response?.statusCode,
    );
  }

  List<Party> _parseParties(dynamic body) {
    final items = body is Map ? body['data'] : body;
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((item) => Party.fromJson(Map<String, dynamic>.from(item)))
        .where((party) => party.id != 0 && party.name.isNotEmpty)
        .toList();
  }
}
