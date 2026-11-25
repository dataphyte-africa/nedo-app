import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

import 'api_interceptor.dart';

class DioClient {
  DioClient({String? baseUrl, Future<void> Function()? onUnauthorized})
    : this._(_normalizeBaseUrl(baseUrl ?? configuredBaseUrl), onUnauthorized);

  static const configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://election_staging.on-forge.com/api/v1',
  );

  static bool get isStagingEnvironment {
    final host = Uri.tryParse(configuredBaseUrl.trim())?.host.toLowerCase();
    return host?.contains('staging') ?? false;
  }

  static String _normalizeBaseUrl(String value) {
    final trimmed = value.trim();
    return trimmed.endsWith('/') ? trimmed : '$trimmed/';
  }

  DioClient._(String resolvedBaseUrl, Future<void> Function()? onUnauthorized)
    : _baseUrl = resolvedBaseUrl,
      dio = Dio(
        BaseOptions(
          baseUrl: resolvedBaseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 20),
          sendTimeout: const Duration(seconds: 20),
        ),
      ) {
    final host = Uri.tryParse(_baseUrl)?.host;
    final allowStagingCertificate = host == 'election_staging.on-forge.com';
    // Flutter web must use its browser adapter so the request actually goes
    // through the browser's fetch/CORS stack. The IO adapter is only valid on
    // native platforms and can fail before a login request is sent.
    if (!kIsWeb && (kDebugMode || allowStagingCertificate)) {
      dio.httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: () {
          final client = HttpClient();
          client.badCertificateCallback = (certificate, host, port) {
            return host == 'election_staging.on-forge.com';
          };
          return client;
        },
      );
    }
    dio.interceptors.add(ApiInterceptor(onUnauthorized: onUnauthorized));
  }

  final Dio dio;
  final String _baseUrl;
}
