import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/hive_service.dart';
import '../models/party.dart';

class PartyRepository {
  PartyRepository(this._client);

  final DioClient _client;

  Future<List<Party>> parties() async {
    try {
      final response = await _client.dio.get('/parties');
      final parties = _parseParties(response.data);
      await HiveService.saveParties(parties);
      return parties;
    } on DioException catch (error) {
      final cachedParties = HiveService.parties();
      if (cachedParties.isNotEmpty) return cachedParties;
      throw _partyException(error);
    }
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
