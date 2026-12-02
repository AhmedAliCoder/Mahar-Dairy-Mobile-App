import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class OfflineStore {
  OfflineStore._();

  static const _prefix = 'mahar_offline_v1.';

  static Future<Object?> read(String key) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString('$_prefix$key');
    if (encoded == null) return null;
    return jsonDecode(encoded);
  }

  static Future<void> write(String key, Object? value) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      '$_prefix$key',
      jsonEncode(value),
    );
    if (!saved) {
      throw StateError('Local storage could not save offline data.');
    }
  }

  static Future<void> remove(String key) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('$_prefix$key');
  }
}
