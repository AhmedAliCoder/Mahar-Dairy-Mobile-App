import 'package:flutter/material.dart';

class TColors {
  TColors._();

  //App Basic Color
  static const Color primaryColor = Color(0xFF198754);
  static const Color darkGreen = Color(0xFF14532D);
  static const Color lightGreen = Color(0xFFE8F5E9);
  static const Color appBackground = Color(0xFFF7FAF7);
  static const Color secondaryColor = Color.fromARGB(255, 247, 224, 192);
  static const Color accent = Colors.lightGreenAccent;

  //Text Color
  static const Color textPrimary = Color.fromARGB(255, 54, 54, 54);
  static const Color textSecondary = Colors.blueGrey;
  static const Color textWhite = Colors.white;

  //Background Color
  static const Color light = Colors.white;
  static const Color dark = Colors.black;
  static const Color primaryBackground = appBackground;

  //Backgrond Container Coloe
  static const Color lightContainer = Colors.white;
  static const Color darkContainer = Colors.black;

  //Button Color
  static const Color buttonPrimary = Colors.green;
  static const Color buttonSecondary = Colors.grey;
  static const Color buttonDisabled = Colors.white;

  //Border Color
  static const Color borderPrimary = Colors.green;
  static const Color borderSecondary = Colors.white;

  //Live, Sold and Unsold Color
  static const Color live = Color.fromARGB(255, 249, 0, 0);
  static const Color sold = Color.fromARGB(255, 17, 255, 1);
  static const Color unSold = Color.fromARGB(255, 217, 255, 1);

  //Error and Validation Colors
  static const Color error = Colors.red;
  static const Color success = Colors.green;
  static const Color warning = Colors.orange;
  static const Color info = Colors.blue;

  //Neutral Shades
  static const Color black = Colors.black;
  static const Color darkerGrey = Color.fromARGB(255, 65, 64, 64);
  static const Color darkGrey = Color.fromARGB(255, 104, 104, 104);
  static const Color grey = Colors.grey;
  static const Color lightGrey = Color.fromARGB(255, 218, 217, 217);
  static const Color softGrey = Color.fromARGB(255, 141, 132, 132);
  static const Color white = Colors.white;

  //Gradient Color
  static const Gradient linearGradient = LinearGradient(
    begin: Alignment(0.0, 0.0),
    end: Alignment(0.707, 0.707),
    colors: [Color(0xffff9a9e), Color(0xfffad0c4), Color(0xfffad0c4)],
  );
}
