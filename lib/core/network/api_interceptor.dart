import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../storage/shared_prefs_service.dart';
import 'api_exception.dart';

class ApiInterceptor extends Interceptor {
  ApiInterceptor({this.onUnauthorized});

  final Future<void> Function()? onUnauthorized;
  Future<void>? _unauthorizedAction;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = SharedPrefsService.token;
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers['Accept'] = 'application/json';
    _logRequest(options);
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _logResponse(response);
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    _logError(err);
    if (err.response?.statusCode == 401 && SharedPrefsService.token != null) {
      _unauthorizedAction ??= _handleUnauthorized();
      await _unauthorizedAction;
    }
    final message = switch (err.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout =>
        'The request timed out. Please try again.',
      DioExceptionType.connectionError => 'No internet connection.',
      _ =>
        err.response?.data is Map
            ? (err.response?.data['message']?.toString() ??
                  'Something went wrong.')
            : 'Something went wrong.',
    };
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: ApiException(message, statusCode: err.response?.statusCode),
      ),
    );
  }

  Future<void> _handleUnauthorized() async {
    try {
      await onUnauthorized?.call();
    } finally {
      _unauthorizedAction = null;
    }
  }

  void _logRequest(RequestOptions options) {
    if (!kDebugMode) return;
    debugPrint('[API Request] ${options.method} ${options.uri}');
    if (options.data != null) {
      debugPrint('[API Payload]\n${_pretty(options.data)}');
    }
  }

  void _logResponse(Response response) {
    if (!kDebugMode) return;
    debugPrint(
      '[API Response] ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.uri}',
    );
    debugPrint('[API Body]\n${_pretty(response.data)}');
  }

  void _logError(DioException error) {
    if (!kDebugMode) return;
    debugPrint(
      '[API Error] ${error.response?.statusCode ?? error.type.name} ${error.requestOptions.method} ${error.requestOptions.uri}',
    );
    if (error.requestOptions.data != null) {
      debugPrint('[API Error Payload]\n${_pretty(error.requestOptions.data)}');
    }
    if (error.response?.data != null) {
      debugPrint('[API Error Body]\n${_pretty(error.response?.data)}');
    } else if (error.error != null) {
      debugPrint('[API Error Message] ${error.error}');
    }
  }

  String _pretty(Object? value) {
    final normalized = _normalize(value);
    if (normalized is Map || normalized is List) {
      return const JsonEncoder.withIndent('  ').convert(normalized);
    }
    return normalized?.toString() ?? 'null';
  }

  Object? _normalize(Object? value) {
    if (value is FormData) {
      return {
        for (final field in value.fields)
          field.key: _redact(field.key, field.value),
        for (final file in value.files)
          file.key: {
            'filename': file.value.filename,
            'contentType': file.value.contentType?.toString(),
            'length': file.value.length,
          },
      };
    }
    if (value is Map) {
      return value.map(
        (key, item) => MapEntry(key.toString(), _redact(key.toString(), item)),
      );
    }
    if (value is List) {
      return value.map(_normalize).toList();
    }
    if (value is MultipartFile) {
      return {
        'filename': value.filename,
        'contentType': value.contentType?.toString(),
        'length': value.length,
      };
    }
    return value;
  }

  Object? _redact(String key, Object? value) {
    final normalizedKey = key.toLowerCase();
    if (normalizedKey.contains('password') ||
        normalizedKey.contains('token') ||
        normalizedKey.contains('secret')) {
      return '[REDACTED]';
    }
    return _normalize(value);
  }
}
