import 'dart:convert';
import 'package:dio/dio.dart';
import '../error/app_failure.dart';

AppFailure apiFailure(DioException error) {
  final response = error.response;
  if (response == null) {
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError => const AppFailure(FailureCategory.network),
      _ => const AppFailure(FailureCategory.unexpected),
    };
  }
  final status = response.statusCode ?? 0;
  dynamic data = response.data;
  if (data is List<int>) {
    try {
      data = jsonDecode(utf8.decode(data));
    } catch (_) {
      data = null;
    }
  }
  final code = data is Map && data['code'] is String ? data['code'] as String : null;
  return AppFailure(AppFailure.categoryForStatus(status), code: code, statusCode: status);
}
