import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TokenStorage {
  TokenStorage._();

  static const _storage = FlutterSecureStorage();
  static const _key = 'mahar_dairy_access_token';

  static Future<String?> read() async {
    await _removeLegacyTokens();
    return _storage.read(key: _key);
  }

  static Future<void> write(String token) async {
    await _removeLegacyTokens();
    await _storage.write(key: _key, value: token);
  }

  static Future<void> clear() async {
    await _storage.delete(key: _key);
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('token');
    await preferences.remove('authToken');
    await preferences.remove('userId');
    await preferences.remove('role');
    await preferences.remove('isLoggedIn');
  }

  static Future<void> _removeLegacyTokens() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool('legacyAuthTokensRemoved') == true) return;
    await preferences.remove('token');
    await preferences.remove('authToken');
    await preferences.setBool('legacyAuthTokensRemoved', true);
  }
}
