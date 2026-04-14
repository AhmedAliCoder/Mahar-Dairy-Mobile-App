import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/cards/attribute_card.dart';
import 'package:online_cattle_mandi/common/widgets/image/circular_image.dart';
import 'package:online_cattle_mandi/common/widgets/text/section_heading.dart';
import 'package:online_cattle_mandi/common/widgets/text/user_title_with_verify_icon.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/enums.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class TProductMetaData extends StatelessWidget {
  const TProductMetaData({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// 🐂 BASIC INFO
        Text(
          "Premium Sahiwal Bull",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 8),
        Text(
          "Rs. 350,000",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: TColors.primaryColor,
          ),
        ),
        SizedBox(height: 5),
        Row(
          children: [
            Icon(Icons.location_on),
            SizedBox(width: 2),
            Text("Nawabshah, Sindh", style: TextStyle(color: Colors.grey)),
          ],
        ),
        const SizedBox(height: TSizes.spaceBtwItems / 2),
        //Seller
        Row(
          children: [
            CircleImage(imageURL: "assets/cow/cow1.jpg", radius: 15),
            const SizedBox(width: TSizes.spaceBtwItems / 2),
            const UserTitleWithVerifyIcon(
              title: "Alan Khan Mari",
              textSize: TextSizes.large,
              isVerified: true,
            ),
          ],
        ),
        const SizedBox(height: TSizes.spaceBtwItems / 2),
        const Divider(),
        TSectionHeading(title: "Cattle Detail", showActionButton: false),
        const SizedBox(height: TSizes.spaceBtwItems / 2),

        /// 📊 HIGHLIGHTS
        GridView.count(
          padding: EdgeInsets.zero,
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 2.2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: const [
            AttributeCard(icon: Icons.pets, title: "Breed", value: "Sahiwal"),
            AttributeCard(icon: Icons.female, title: "Gender", value: "Female"),
            AttributeCard(
              icon: Icons.calendar_today,
              title: "Age",
              value: "2.5 Years",
            ),
            AttributeCard(icon: Icons.scale, title: "Weight", value: "450 KG"),
            AttributeCard(
              icon: Icons.local_drink,
              title: "Milk",
              value: "2 ltr/day",
            ),
            AttributeCard(
              icon: Icons.color_lens,
              title: "Color",
              value: "White & Brown",
            ),
          ],
        ),
      ],
    );
  }
}
