import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/hive_service.dart';
import '../models/dashboard_data.dart';

const dashboardEndpoint = '/dashboard';

class DashboardRepository {
  DashboardRepository(this._client);

  final DioClient _client;

  Future<DashboardData> dashboard({required String userId}) async {
    try {
      final response = await _client.dio.get(dashboardEndpoint);
      final data = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : <String, dynamic>{};
      await HiveService.saveUserData('dashboard', userId, data);
      return DashboardData.fromJson(data);
    } on DioException {
      final cached = HiveService.userData('dashboard', userId);
      if (cached != null) return DashboardData.fromJson(cached);
      rethrow;
    }
  }
}
