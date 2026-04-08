import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class TNotificationIcon extends StatelessWidget {
  const TNotificationIcon({
    super.key,
    required this.onPressed,
    required this.iconColor,
  });

  final VoidCallback onPressed;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: TSizes.md),
      child: Stack(
        children: [
          IconButton(
            onPressed: onPressed,
            icon: Icon(
              size: TSizes.iconLg,
              Icons.notifications,
              color: iconColor,
            ),
          ),
          Positioned(
            right: 0,
            top: 3,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: TColors.secondaryColor,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Center(
                child: Text(
                  "2",
                  style: Theme.of(context).textTheme.labelLarge!.apply(
                    color: TColors.black,
                    fontSizeFactor: 0.8,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
