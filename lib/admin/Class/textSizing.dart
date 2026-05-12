import 'package:flutter/material.dart';

class ScreenSize {
  final BuildContext context;

  ScreenSize(this.context);

  // 📱 Screen sizes
  double get width => MediaQuery.of(context).size.width;
  double get height => MediaQuery.of(context).size.height;

  // ✍️ Text sizes (responsive)
  double get header1 => width / 17;
  double get header2 => width / 18;
  double get header3 => width / 19;
  double get header4 => width / 20;
  double get header5 => width / 21;
  double get header6 => width / 22;
  double get paragraph => width / 26;
}
