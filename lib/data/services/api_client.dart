import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mahar_dairy_farm/utils/constants/api_constants.dart';
import 'package:mahar_dairy_farm/utils/local_storage/token_storage.dart';

class ApiClient {
  static http.Client _client = http.Client();

  @visibleForTesting
  static http.Client get clientForTesting => _client;

  @visibleForTesting
  static set clientForTesting(http.Client client) => _client = client;

  @visibleForTesting
  static Future<String?> Function() tokenReaderForTesting = TokenStorage.read;

  static Future<Map<String, dynamic>> get(
    String path, {
    bool authenticated = false,
  }) async {
    return _send('GET', path, authenticated: authenticated);
  }

  static Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> data, {
    bool authenticated = false,
    String? idempotencyKey,
  }) async {
    return _send(
      'POST',
      path,
      data: data,
      authenticated: authenticated,
      idempotencyKey: idempotencyKey,
    );
  }

  static Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> data, {
    bool authenticated = false,
  }) async {
    return _send('PATCH', path, data: data, authenticated: authenticated);
  }

  static Future<Map<String, dynamic>> delete(
    String path, {
    bool authenticated = false,
  }) async {
    return _send('DELETE', path, authenticated: authenticated);
  }

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? data,
    bool authenticated = false,
    String? idempotencyKey,
  }) async {
    final uri = Uri.parse('${APIConstants.baseUrl}/api/$path');
    final headers = <String, String>{'Accept': 'application/json'};
    if (data != null) {
      headers['Content-Type'] = 'application/json';
    }
    if (authenticated) {
      final token = await tokenReaderForTesting();
      if (token == null || token.isEmpty) {
        throw const ApiException('Please sign in to continue.');
      }
      headers['Authorization'] = 'Bearer $token';
    }
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      headers['Idempotency-Key'] = idempotencyKey;
    }

    final request = http.Request(method, uri)..headers.addAll(headers);
    if (data != null) {
      request.body = jsonEncode(data);
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 15)),
      );
    } on TimeoutException catch (error) {
      if (kDebugMode) {
        debugPrint(
          'API request timed out: ${request.method} ${uri.origin}${uri.path} '
          '(${error.message ?? 'timeout'})',
        );
      }
      throw const ApiException(
        'Unable to connect to the server. Please try again.',
      );
    } on http.ClientException catch (error) {
      if (kDebugMode) {
        debugPrint(
          'API request could not reach the server: '
          '${request.method} ${uri.origin}${uri.path} (${error.message})',
        );
      }
      throw const ApiException(
        'Unable to connect to the server. Please try again.',
      );
    }
    if (kDebugMode && path == 'auth/login') {
      debugPrint(
        'Login API response: ${request.method} ${uri.origin}${uri.path} '
        '-> ${response.statusCode}.',
      );
    }
    final dynamic decoded;
    try {
      decoded =
          response.body.isEmpty
              ? <String, dynamic>{}
              : jsonDecode(response.body);
    } on FormatException {
      throw ApiException(
        'The server returned an invalid response (${response.statusCode}).',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw ApiException(
        'The server returned an unexpected response (${response.statusCode}).',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (authenticated && response.statusCode == 401) {
        await TokenStorage.clear();
      }
      final error = decoded['error'];
      throw ApiException(
        error is String && error.isNotEmpty
            ? error
            : 'Request failed with status ${response.statusCode}.',
        statusCode: response.statusCode,
        code: decoded['code'] is String ? decoded['code'] as String : null,
      );
    }
    return decoded;
  }
}

@immutable
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() => message;
}
