import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/image/circular_image.dart';
import 'package:online_cattle_mandi/common/widgets/text/user_title_with_verify_icon.dart';
import 'package:online_cattle_mandi/common/widgets/text/animal_type_text.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class TCartItem extends StatelessWidget {
  const TCartItem({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        //Image
        CircleImage(imageURL: "assets/cow/cow1.jpg"),
        const SizedBox(width: TSizes.spaceBtwItems),

        //Title, Price and Size
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const UserTitleWithVerifyIcon(title: "Ahmed Ali Mahar"),
              const AnimalTypeText(title: "Goat", maxLine: 1),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: "Color ",
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    TextSpan(
                      text: "Green ",
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    TextSpan(
                      text: "Size ",
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    TextSpan(
                      text: "UK 18",
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
