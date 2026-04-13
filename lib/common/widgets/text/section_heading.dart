import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

class TSectionHeading extends StatelessWidget {
  const TSectionHeading({
    super.key,
    this.onPressed,
    this.textColor,
    this.buttonTextColor = TColors.primaryColor,
    this.buttonTitle = 'View all',
    required this.title,
    this.showActionButton = true,
    this.horizontalPadding = 0, // Default to zero
  });

  final void Function()? onPressed;
  final Color? textColor, buttonTextColor;
  final String title, buttonTitle;
  final bool showActionButton;
  final double horizontalPadding; // Always non-null

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.apply(color: textColor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (showActionButton)
          TextButton(
            onPressed: onPressed,
            child: Text(buttonTitle, style: TextStyle(color: buttonTextColor)),
          ),
      ],
    );
  }
}
