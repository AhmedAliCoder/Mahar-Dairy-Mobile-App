import 'package:flutter/foundation.dart';

class APIConstants {
<<<<<<< HEAD
  static const String tSecretAPIKey =
      "cwt_live_b2da6ds3df3e785v8ddc59198f7615ba";

  // Aapke PC ka asal Wi-Fi IP address
  static const String pcIPAddress = "10.17.19.78";

  // 🔴 Data Cable (Real Mobile) par test karne ke liye isay 'true' rakhein.
  // 🔴 Emulator par test karne ke liye isay 'false' kar dein.
  static const bool isPhysicalMobile = true;

  static String get baseUrl {
    if (kIsWeb) {
      // 1. Chrome / Web Browser
      return "http://localhost:5000/api";
    } else if (isPhysicalMobile) {
      // 2. Real Mobile Device (Data Cable)
      return "http://$pcIPAddress:5000/api";
    } else {
      // 3. Android Emulator
      return "http://10.0.2.2:5000/api";
    }
  }
=======
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
}
