import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/widgets/cards/quick_action_card.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class AdminQuickAction extends StatelessWidget {
  const AdminQuickAction({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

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
                onTap: () => onNavigate(3),
              ),
            ),
            const SizedBox(width: TSizes.spaceBtwItems),
            Expanded(
              child: QuickActionCard(
                icon: Icons.people,
                title: "Users",
                color: TColors.primaryColor,
                positionIndex: 1, // circle BR
                onTap: () => onNavigate(1),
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
                icon: Icons.pets,
                title: "Animals",
                color: TColors.primaryColor,
                positionIndex: 2, // circle BR
                onTap: () => onNavigate(2),
              ),
            ),
            const SizedBox(width: TSizes.spaceBtwItems),
            Expanded(
              child: QuickActionCard(
                icon: Icons.settings,
                title: "Setting",
                color: TColors.primaryColor,
                positionIndex: 3, // circle BR
                onTap: () => onNavigate(4),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
