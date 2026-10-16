import 'dart:convert';
import 'package:http/http.dart' as http;
<<<<<<< HEAD
import 'package:mahar_dairy_farm/utils/http/api_client.dart';

class THttpHelper {
  static String get _baseUrl => ApiClient.baseUrl;
=======
import 'package:mahar_dairy_farm/utils/constants/api_constants.dart';

class THttpHelper {
  static const String _baseUrl = APIConstants.baseUrl;
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48

  static Future<Map<String, dynamic>> get(String endpoint) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/$endpoint'),
      headers: await ApiClient.jsonHeaders(),
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> post(
    String endpoint,
    dynamic data,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/$endpoint'),
      headers: await ApiClient.jsonHeaders(),
      body: json.encode(data),
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> put(String endpoint, dynamic data) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/$endpoint'),
      headers: await ApiClient.jsonHeaders(),
      body: json.encode(data),
    );
    return _handleResponse(response);
  }

  static Future<Map<String, dynamic>> delete(String endpoint) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/$endpoint'),
      headers: await ApiClient.jsonHeaders(),
    );
    return _handleResponse(response);
  }

  static Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.statusCode == 200 || response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load data:${response.statusCode}');
    }
  }
}
