import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../models/app_user.dart';

class AuthResult {
  const AuthResult(this.token, this.user);
  final String token;
  final AppUser user;
}

class AuthRepository {
  AuthRepository(this._client);
  final DioClient _client;

  Future<AuthResult> login(String email, String password) async {
    final response = await _client.dio.post(
      '/contributor/login',
      data: FormData.fromMap({'email': email, 'password': password}),
      options: Options(
        contentType: Headers.multipartFormDataContentType,
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    final data = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    final token = data['token']?.toString();
    final contributor = data['contributor'];

    if (token != null && contributor is Map) {
      return AuthResult(
        token,
        AppUser.fromJson(Map<String, dynamic>.from(contributor)),
      );
    }

    throw ApiException(
      data['message']?.toString() ?? 'Invalid email or password.',
      statusCode: response.statusCode,
    );
  }

  Future<AuthResult> register(Map<String, dynamic> payload) async {
    final response = await _client.dio.post(
      '/contributor/register',
      data: payload,
      options: Options(
        contentType: Headers.jsonContentType,
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    final data = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    final token = data['token']?.toString();
    final contributor = data['contributor'];

    if (token != null && contributor is Map) {
      return AuthResult(
        token,
        AppUser.fromJson(Map<String, dynamic>.from(contributor)),
      );
    }

    throw ApiException(
      data['message']?.toString() ?? 'Registration failed.',
      statusCode: response.statusCode,
    );
  }

  Future<void> logout() async {
    await _client.dio.post('/contributor/logout');
  }

  Future<AppUser> profile() async {
    final response = await _client.dio.get('/contributor/profile');
    final body = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    final data = body['data'];
    if (data is Map) {
      return AppUser.fromJson(Map<String, dynamic>.from(data));
    }
    throw const ApiException('Unable to load profile.');
  }
}
