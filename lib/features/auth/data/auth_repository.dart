import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../models/app_user.dart';

const accountDeletionEndpoint = '/contributor/account';
const accountDeletionPasswordField = 'password';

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

  Future<String> forgotPassword(String email) async {
    final response = await _client.dio.post(
      '/contributor/password/forgot',
      data: {'email': email},
      options: Options(
        contentType: Headers.jsonContentType,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    final body = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    if (response.statusCode != null && response.statusCode! < 300) {
      return body['message']?.toString() ??
          'A password reset code has been sent to your email.';
    }
    throw ApiException(
      body['message']?.toString() ?? 'Unable to send password reset code.',
      statusCode: response.statusCode,
    );
  }

  Future<String> resetPassword({
    required String email,
    required String otp,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await _client.dio.post(
      '/contributor/password/reset',
      data: {
        'email': email,
        'otp': otp,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
      options: Options(
        contentType: Headers.jsonContentType,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    final body = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    if (response.statusCode != null && response.statusCode! < 300) {
      return body['message']?.toString() ?? 'Password reset successfully.';
    }
    throw ApiException(
      body['message']?.toString() ?? 'Unable to reset password.',
      statusCode: response.statusCode,
    );
  }

  Future<String> updatePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await _client.dio.put(
      '/contributor/password',
      data: {
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
      options: Options(
        contentType: Headers.jsonContentType,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    final body = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    if (response.statusCode != null && response.statusCode! < 300) {
      return body['message']?.toString() ?? 'Password updated successfully.';
    }
    throw ApiException(
      body['message']?.toString() ?? 'Unable to update password.',
      statusCode: response.statusCode,
    );
  }

  Future<void> logout() async {
    await _client.dio.post('/contributor/logout');
  }

  Future<void> deleteAccount({
    required String token,
    required String password,
  }) async {
    await _client.dio.delete(
      accountDeletionEndpoint,
      data: FormData.fromMap({accountDeletionPasswordField: password}),
      options: Options(
        contentType: Headers.multipartFormDataContentType,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ),
    );
  }

  Future<AppUser> profile() async {
    final response = await _client.dio.get('/contributor/profile');
    final body = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    final contributor = _contributorFrom(body);
    if (contributor != null) {
      return AppUser.fromJson(contributor);
    }
    throw const ApiException('Unable to load profile.');
  }

  Future<AppUser> updateProfile(Map<String, dynamic> payload) async {
    final response = await _client.dio.post(
      '/contributor/profile',
      data: FormData.fromMap(payload),
      options: Options(contentType: Headers.multipartFormDataContentType),
    );
    final body = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    final contributor = _contributorFrom(body);
    if (contributor != null) {
      final user = AppUser.fromJson(contributor);
      if (user.hasCompleteLocation) return user;
    }
    return profile();
  }

  Map<String, dynamic>? _contributorFrom(Map<String, dynamic> body) {
    final value = body['data'] ?? body['contributor'];
    if (value is! Map) return null;
    final data = Map<String, dynamic>.from(value);
    final nested = data['contributor'] ?? data['data'];
    if (nested is Map) return Map<String, dynamic>.from(nested);
    return data;
  }
}
