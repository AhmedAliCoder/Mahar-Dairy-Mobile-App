import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/Class/colorPallete.dart';
import 'package:mahar_dairy_farm/admin/Class/textSizing.dart';
import 'package:mahar_dairy_farm/admin/Widget/Text1.dart';

class sampleScreen extends StatelessWidget {
  final Color backgroundColor;
  const sampleScreen({super.key, required this.backgroundColor});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: backgroundColor),
      backgroundColor: backgroundColor,
      body: Center(
        child: Text1(fontColor: whiteColor, fontSize: 14, text: "Comming Soon"),
      ),
    );
  }
}
