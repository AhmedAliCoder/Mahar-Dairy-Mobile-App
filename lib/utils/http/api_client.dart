import 'package:mahar_dairy_farm/utils/local_storage/token_storage.dart';

import '../constants/api_constants.dart';

class ApiClient {
  ApiClient._();

  static String get baseUrl => APIConstants.baseUrl;

  static Future<Map<String, String>> authHeader() async {
    final token = await TokenStorage.read();
    if (token == null || token.isEmpty) return {};
    return {'Authorization': 'Bearer $token'};
  }

  static Future<Map<String, String>> jsonHeaders() async {
    return {'Content-Type': 'application/json', ...await authHeader()};
  }
}
