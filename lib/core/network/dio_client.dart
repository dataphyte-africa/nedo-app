import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

import 'api_interceptor.dart';

class DioClient {
  DioClient({String? baseUrl})
    : this._(
        baseUrl ??
            const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: 'https://election_staging.on-forge.com/api/v1/',
            ),
      );

  DioClient._(String resolvedBaseUrl)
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
    if (kDebugMode || allowStagingCertificate) {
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
    dio.interceptors.add(ApiInterceptor());
  }

  final Dio dio;
  final String _baseUrl;
}
