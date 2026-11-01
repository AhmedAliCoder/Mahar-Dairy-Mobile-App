import 'package:flutter/foundation.dart';

class DemoAccounts {
  static const usernames = {'admin', 'user'};

  static bool get enabled => kDebugMode;

  static bool isDemoUsername(String value) {
    return usernames.contains(value.trim().toLowerCase());
  }

  static bool isAllowedIdentifier(String value) {
    final identifier = value.trim();
    if (identifier.isEmpty) return false;
    if (enabled && isDemoUsername(identifier)) return true;
    return identifier.contains('@');
  }
}
