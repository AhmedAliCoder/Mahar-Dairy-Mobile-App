import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/enums.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class UserTitleWithVerifyIcon extends StatelessWidget {
  const UserTitleWithVerifyIcon({
    super.key,
    required this.title,
    this.maxLines = 1,
    this.textColor,
    this.iconColor = TColors.primaryColor,
    this.iconSize = TSizes.iconSm,
    this.textAlign = TextAlign.center,
    this.textSize = TextSizes.small,
    this.isVerified = false,
  });

  final String title;
  final int maxLines;
  final Color? textColor, iconColor;
  final TextAlign textAlign;
  final TextSizes textSize;
  final double iconSize;
  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          textAlign: textAlign,
          overflow: TextOverflow.ellipsis,
          maxLines: maxLines,
          style:
              textSize == TextSizes.small
                  ? Theme.of(
                    context,
                  ).textTheme.labelMedium!.apply(color: textColor)
                  : textSize == TextSizes.medium
                  ? Theme.of(
                    context,
                  ).textTheme.bodyLarge!.apply(color: textColor)
                  : textSize == TextSizes.large
                  ? Theme.of(
                    context,
                  ).textTheme.titleLarge!.apply(color: textColor)
                  : Theme.of(
                    context,
                  ).textTheme.bodyMedium!.apply(color: textColor),
        ),

        if (isVerified) ...[
          const SizedBox(width: TSizes.xs),
          Icon(Icons.verified, color: iconColor, size: iconSize),
        ],
      ],
    );
  }
}
