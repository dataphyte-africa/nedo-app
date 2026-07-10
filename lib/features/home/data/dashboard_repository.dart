import '../../../core/network/dio_client.dart';
import '../models/dashboard_data.dart';

class DashboardRepository {
  DashboardRepository(this._client);

  final DioClient _client;

  Future<DashboardData> dashboard() async {
    final response = await _client.dio.get('/contributor/dashboard');
    final data = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    return DashboardData.fromJson(data);
  }
}
