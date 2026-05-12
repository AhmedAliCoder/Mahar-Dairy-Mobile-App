import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/Class/colorPallete.dart';
import 'package:mahar_dairy_farm/admin/Class/textSizing.dart';
import 'package:mahar_dairy_farm/admin/Widget/Text1.dart';

// ignore: must_be_immutable
class RowWithTextAndImage extends StatelessWidget {
  String text1, imgUrl;
  RowWithTextAndImage({required this.text1, required this.imgUrl, super.key});

  @override
  Widget build(BuildContext context) {
    final size = ScreenSize(context);
    double screenHeight = size.height;
    double screenWidth = size.width;

    return Row(
      children: [
        Image(
          image: AssetImage(imgUrl),
          width: screenHeight * .030,
          height: screenHeight * .030,
        ),
        SizedBox(width: screenWidth * .015),
        Text1(
          fontColor: lightBlackColor,
          fontSize: screenWidth * .05,
          text: text1,
        ),
      ],
    );
  }
}
