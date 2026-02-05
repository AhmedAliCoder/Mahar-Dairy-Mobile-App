import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/common_image_text/vertical_image_text.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

class THomeCategeries extends StatelessWidget {
  const THomeCategeries({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: 10,
        scrollDirection: Axis.horizontal,
        itemBuilder: (_, index) {
          return TVerticalImageText(
            image: "assets/buffalo/buffalo2.jpg",
            title: "Live",
            textColor: TColors.black,
            onTap: () {},
          );
        },
      ),
    );
  }
}
