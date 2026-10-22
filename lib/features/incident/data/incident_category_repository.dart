import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/hive_service.dart';
import '../models/incident_category.dart';

const electionReportCategoriesEndpoint = '/election-reports/categories';

class IncidentCategoryRepository {
  IncidentCategoryRepository(this._client);

  final DioClient _client;

  Future<List<IncidentCategory>> categories() async {
    try {
      final response = await _client.dio.get(electionReportCategoriesEndpoint);
      final categories = _parseCategories(response.data);
      await HiveService.saveIncidentCategories(categories);
      return categories;
    } on DioException catch (error) {
      final cachedCategories = HiveService.incidentCategories();
      if (cachedCategories.isNotEmpty) return cachedCategories;
      final original = error.error;
      if (original is ApiException) throw original;
      throw ApiException(
        'Unable to fetch report categories.',
        statusCode: error.response?.statusCode,
      );
    }
  }

  List<IncidentCategory> _parseCategories(dynamic body) {
    final items = body is Map ? body['data'] : body;
    if (items is! List) return const [];
    return deduplicateIncidentCategories(
      items.whereType<Map>().map(
        (item) => IncidentCategory.fromJson(Map<String, dynamic>.from(item)),
      ),
    );
  }
}
