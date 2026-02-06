import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class QuickActionCard extends StatelessWidget {
  const QuickActionCard({
    required this.icon,
    required this.title,
    this.textColor = TColors.black,
    this.iconColor = TColors.black,
  });
  final IconData icon;
  final String title;
  final Color textColor, iconColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(TSizes.sm),
      decoration: BoxDecoration(
        color: TColors.primaryColor,
        borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 24, color: iconColor),
          const SizedBox(height: TSizes.spaceBtwIcon / 2),
          Text(title, style: textTheme.labelSmall?.copyWith(color: textColor)),
        ],
      ),
    );
  }
}
