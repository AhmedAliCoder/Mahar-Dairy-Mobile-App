import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/user/screens/notification/notification_screen.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/home_appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/icon/notification_icon.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class HomeAppBar extends StatelessWidget {
  const HomeAppBar({
    super.key,
    this.headingColor = TColors.white,
    this.subHeadingColor = TColors.white,
    this.title,
    this.actions,
  });
  final Widget? title;
  final Color? headingColor, subHeadingColor;
  final List<Widget>? actions;
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return THomeAppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "Mahar Dairy Farm",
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
          onPressed: () async {
            await Navigator.push<void>(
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
