import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/styles/shadow.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class DashboardCard extends StatelessWidget {
  final String number;
  final String title;
  final Color color;
  final IconData icon;

  const DashboardCard({
    super.key,
    required this.number,
    required this.title,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      height: 140,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [TShadowStyle.verticalProductShadow],
      ),
      child: Stack(
        children: [
          /// White Curved Shape
          Positioned(
            bottom: -10,
            left: -10,
            child: Container(
              height: 70,
              width: 70,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),

          /// Text Content
          Padding(
            padding: const EdgeInsets.all(TSizes.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(color: TColors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  number,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(color: TColors.white),
                ),
              ],
            ),
          ),

          /// Icon inside curve
          Positioned(
            bottom: 14,
            left: 14,
            child: Icon(icon, size: 32, color: color),
          ),
        ],
      ),
    );
  }
}
