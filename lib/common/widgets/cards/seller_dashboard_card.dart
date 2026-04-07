import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/styles/shadow.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class SellerDashboardCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const SellerDashboardCard({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    const double circleSize = 70;
    const double circleLeftOffset = -5;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: TColors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [TShadowStyle.verticalProductShadow],
        ),
        child: Stack(
          children: [
            /// Colored Circle
            Positioned(
              bottom: -5,
              left: circleLeftOffset,
              child: Container(
                height: circleSize,
                width: circleSize,
                decoration: const BoxDecoration(
                  color: TColors.primaryColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),

            /// Icon inside circle
            Positioned(
              bottom: 20,
              left: 15,
              child: Icon(icon, size: TSizes.iconMd, color: TColors.white),
            ),

            /// Text (Start after circle)
            Padding(
              padding: EdgeInsets.only(left: circleSize - circleLeftOffset),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: TColors.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
