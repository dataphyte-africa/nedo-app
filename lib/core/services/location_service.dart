import 'package:dio/dio.dart';

import '../models/location_option.dart';
import '../models/polling_unit.dart';
import '../network/api_exception.dart';
import '../network/dio_client.dart';
import '../storage/hive_service.dart';

const resolveStateEndpoint = '/locations/resolve-state';

class LocationService {
  LocationService(this._client);

  final DioClient _client;

  Future<List<LocationOption>> states() async {
    try {
      final response = await _client.dio.get('/locations/states');
      return _parseOptions(response.data);
    } on DioException catch (error) {
      throw _locationException(error, 'Unable to fetch states.');
    }
  }

  Future<LocationOption> resolveState({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await _client.dio.get(
        resolveStateEndpoint,
        queryParameters: {'latitude': latitude, 'longitude': longitude},
        options: Options(contentType: Headers.jsonContentType),
      );
      final body = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : <String, dynamic>{};
      final data = body['data'];
      if (data is Map) {
        final state = LocationOption.fromJson(Map<String, dynamic>.from(data));
        if (state.id != 0 && state.name.isNotEmpty) return state;
      }
      throw const ApiException(
        'Unable to resolve your state from your location.',
      );
    } on DioException catch (error) {
      throw _locationException(
        error,
        'Unable to resolve your state from your location.',
      );
    }
  }

  Future<List<LocationOption>> lgas(int stateId) async {
    try {
      final response = await _client.dio.get('/locations/states/$stateId/lgas');
      return _parseOptions(response.data);
    } on DioException catch (error) {
      throw _locationException(error, 'Unable to fetch LGAs.');
    }
  }

  Future<List<LocationOption>> registrationAreas(int lgaId) async {
    try {
      final response = await _client.dio.get(
        '/locations/lgas/$lgaId/registration-areas',
      );
      final areas = _parseOptions(response.data);
      await HiveService.saveRegistrationAreas(lgaId, areas);
      return areas;
    } on DioException catch (error) {
      final cachedAreas = HiveService.registrationAreas(lgaId);
      if (cachedAreas.isNotEmpty) return cachedAreas;
      throw _locationException(error, 'Unable to fetch registration areas.');
    }
  }

  Future<List<PollingUnit>> pollingUnits(int lgaId) async {
    try {
      final response = await _client.dio.get(
        '/locations/lgas/$lgaId/polling-units',
      );
      final units = _parsePollingUnits(response.data);
      await HiveService.savePollingUnits(lgaId, units);
      return units;
    } on DioException catch (error) {
      final cachedUnits = HiveService.pollingUnits(lgaId);
      if (cachedUnits.isNotEmpty) return cachedUnits;
      throw _locationException(error, 'Unable to fetch polling units.');
    }
  }

  ApiException _locationException(DioException error, String fallback) {
    final original = error.error;
    if (original is ApiException) return original;
    return ApiException(fallback, statusCode: error.response?.statusCode);
  }

  List<LocationOption> _parseOptions(dynamic body) {
    final items = body is Map ? body['data'] : body;
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((item) => LocationOption.fromJson(Map<String, dynamic>.from(item)))
        .where((item) => item.id != 0 && item.name.isNotEmpty)
        .toList();
  }

  List<PollingUnit> _parsePollingUnits(dynamic body) {
    final items = body is Map ? body['data'] : body;
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((item) => PollingUnit.fromJson(Map<String, dynamic>.from(item)))
        .where((unit) => unit.id != 0 && unit.name.isNotEmpty)
        .toList();
  }
}
