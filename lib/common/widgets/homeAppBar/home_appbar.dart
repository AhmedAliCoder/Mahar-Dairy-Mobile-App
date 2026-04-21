import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/common/widgets/icon/notification_icon.dart';
import 'package:online_cattle_mandi/seller/screens/notification/notification_screen.dart';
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
            "Pakistan Mandi",
            style: textTheme.headlineMedium?.copyWith(color: headingColor),
          ),
          Text(
            "Cattle Trading App",
            style: textTheme.titleSmall?.copyWith(color: subHeadingColor),
          ),
        ],
      ),
      actions: [
        TNotificationIcon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationScreen()),
            );
          },
          iconColor: TColors.white,
        ),
      ],
    );
  }
}
