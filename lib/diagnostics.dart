import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Only include fields known not to contain server or user data. In particular,
/// Dio errors can carry request headers and bodies, even for failed requests.
String safeDiagnosticMessage(Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    return 'DioException (${error.type.name})'
        '${status == null ? '' : ' HTTP $status'}';
  }
  return error.runtimeType.toString();
}

FlutterErrorDetails safeFlutterErrorDetails(FlutterErrorDetails details) {
  final error = details.exception;
  if (error is! DioException) return details;
  // Do not retain the original exception, context or diagnostic properties.
  return FlutterErrorDetails(
    exception: safeDiagnosticMessage(error),
    stack: details.stack,
    silent: details.silent,
  );
}
