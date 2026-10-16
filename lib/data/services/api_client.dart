import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mahar_dairy_farm/utils/constants/api_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static final http.Client _client = http.Client();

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
  }) async {
    return _send('POST', path, data: data, authenticated: authenticated);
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
  }) async {
    final uri = Uri.parse('${APIConstants.baseUrl}/api/$path');
    final headers = <String, String>{'Accept': 'application/json'};
    if (data != null) {
      headers['Content-Type'] = 'application/json';
    }
    if (authenticated) {
      final preferences = await SharedPreferences.getInstance();
      final token = preferences.getString('authToken');
      if (token == null || token.isEmpty) {
        throw const ApiException('Please sign in to continue.');
      }
      headers['Authorization'] = 'Bearer $token';
    }

    final request = http.Request(method, uri)..headers.addAll(headers);
    if (data != null) {
      request.body = jsonEncode(data);
    }

    final response = await http.Response.fromStream(
      await _client.send(request),
    );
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
