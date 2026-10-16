import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_constants.dart';

class ApiClient {
  ApiClient._();

  static String get baseUrl => APIConstants.baseUrl;

  static Future<Map<String, String>> authHeader() async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('authToken');
    if (token == null || token.isEmpty) return {};
    return {'Authorization': 'Bearer $token'};
  }

  static Future<Map<String, String>> jsonHeaders() async {
    return {'Content-Type': 'application/json', ...await authHeader()};
  }
}
