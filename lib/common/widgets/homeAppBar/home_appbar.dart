import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/common/widgets/products/notification_icon.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

class THomeAppBar extends StatelessWidget {
  const THomeAppBar({
    super.key,
    this.headingColor = TColors.white,
    this.subHeadingColor = TColors.white,
  });

  final Color? headingColor, subHeadingColor;
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return TAppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "Home",
            style: textTheme.headlineMedium?.copyWith(color: headingColor),
          ),
          Text(
            "Online Cattle Mandi",
            style: textTheme.titleSmall?.copyWith(color: subHeadingColor),
          ),
        ],
      ),
      actions: [
        TNotificationIcon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const Placeholder()),
            );
          },
          iconColor: TColors.white,
        ),
      ],
    );
  }
}
