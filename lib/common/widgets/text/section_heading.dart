import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

class TSectionHeading extends StatelessWidget {
  const TSectionHeading({
    super.key,
    this.onPressed,
    this.textColor,
    this.buttonTitle = 'View all',
    this.buttonTextColor = TColors.primaryColor,
    required this.title,
    this.showActionButton = true,
  });

  final void Function()? onPressed;
  final Color? textColor, buttonTextColor;
  final String title, buttonTitle;
  final bool showActionButton;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall!.apply(color: textColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
