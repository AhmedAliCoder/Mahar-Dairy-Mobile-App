import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/widgets/cards/quick_action_card.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class QuickActionScreen extends StatelessWidget {
  const QuickActionScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: QuickActionCard(
                icon: Icons.gavel,
                title: "Auction",
                color: TColors.primaryColor,
                positionIndex: 0, // circle BR
                onTap: () => onNavigate(2),
              ),
            ),
            const SizedBox(width: TSizes.spaceBtwItems),
            Expanded(
              child: QuickActionCard(
                icon: Icons.settings,
                title: "Settings",
                color: TColors.primaryColor,
                positionIndex: 1, // circle BR
                onTap: () => onNavigate(4),
              ),
            ),
          ],
        ),

      ],
    );
  }
}
