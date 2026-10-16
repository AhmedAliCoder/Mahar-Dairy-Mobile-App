import 'package:flutter/foundation.dart';

class APIConstants {
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );
  static const String _physicalDeviceHost = String.fromEnvironment(
    'API_PHYSICAL_DEVICE_HOST',
    defaultValue: '10.17.19.78',
  );

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl.replaceFirst(RegExp(r'/$'), '');
    }
    if (kIsWeb) {
      return 'http://localhost:5000';
    }
    return 'http://$_physicalDeviceHost:5000';
  }
}
