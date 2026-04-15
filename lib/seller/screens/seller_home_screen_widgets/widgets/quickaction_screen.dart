import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/cards/quick_action_card.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class QuickActionScreen extends StatelessWidget {
  const QuickActionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        /// Row 1
        Row(
          children: [
            Expanded(
              child: QuickActionCard(
                icon: Icons.gavel,
                title: "Auction",
                color: TColors.primaryColor,
                positionIndex: 0, // circle BR
                onTap: () {},
              ),
            ),
            const SizedBox(width: TSizes.spaceBtwItems),
            Expanded(
              child: QuickActionCard(
                icon: Icons.local_shipping,
                title: "Orders",
                color: TColors.primaryColor,
                positionIndex: 1, // circle BR
                onTap: () {},
              ),
            ),
          ],
        ),

        const SizedBox(height: TSizes.spaceBtwItems),

        /// Row 2
        Row(
          children: [
            Expanded(
              child: QuickActionCard(
                icon: Icons.chat,
                title: "Chat",
                color: TColors.primaryColor,
                positionIndex: 2, // circle BR
                onTap: () {},
              ),
            ),
            const SizedBox(width: TSizes.spaceBtwItems),
            Expanded(
              child: QuickActionCard(
                icon: Icons.settings,
                title: "Setting",
                color: TColors.primaryColor,
                positionIndex: 3, // circle BR
                onTap: () {},
              ),
            ),
          ],
        ),
      ],
    );
  }
}
