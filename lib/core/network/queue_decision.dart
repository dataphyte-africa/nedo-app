import 'package:dio/dio.dart';

bool shouldQueueSubmission(Object error) {
  if (error is! DioException) return false;
  if (error.response != null) return false;

  return switch (error.type) {
    DioExceptionType.connectionError ||
    DioExceptionType.connectionTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.unknown => true,
    _ => false,
  };
}
