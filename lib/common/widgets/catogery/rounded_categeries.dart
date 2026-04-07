import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/common_image_text/rounded_image_with_text.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class RoundedCategeries extends StatelessWidget {
  const RoundedCategeries({super.key});

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    return SizedBox(
      height: 80,
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: 10,
        scrollDirection: Axis.horizontal,
        itemBuilder: (_, index) {
          return RoundedImageWithText(
            image: "assets/buffalo/buffalo2.jpg",
            title: "Buffalo",
            textColor: darkMode ? TColors.white : TColors.black,
            onTap: () {},
          );
        },
      ),
    );
  }
}
