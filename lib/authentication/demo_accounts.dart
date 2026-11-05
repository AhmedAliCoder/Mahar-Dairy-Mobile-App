class DemoAccounts {
  static bool isAllowedIdentifier(String value) {
    final identifier = value.trim();
    if (identifier.isEmpty) return false;
    if (identifier.contains('@')) {
      return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(identifier);
    }
    return !RegExp(r'\s').hasMatch(identifier) && identifier.length <= 100;
  }
}
