import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/device/device_helper.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class TAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TAppBar({
    super.key,
    this.title,
    this.actions,
    this.leadingIcon,
    this.leadingOnPressed,
    this.showBackArrow = false,
    this.backgroundColor = TColors.primaryColor,
    this.appBarHeight,
  });

  final String? title;
  final List<Widget>? actions;
  final IconData? leadingIcon;
  final VoidCallback? leadingOnPressed;
  final bool showBackArrow;
  final Color backgroundColor;
  final double? appBarHeight;

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    return AppBar(
      toolbarHeight: appBarHeight,
      backgroundColor: backgroundColor,
      automaticallyImplyLeading: false,
      leading:
          showBackArrow
              ? IconButton(
                iconSize: 28,
                color: darkMode ? TColors.black : TColors.white,
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
              )
              : leadingIcon != null
              ? IconButton(onPressed: leadingOnPressed, icon: Icon(leadingIcon))
              : null,
      title: Text(
        title ?? "",
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(
          context,
        ).textTheme.headlineMedium?.copyWith(color: TColors.white),
      ),
      actions: actions,
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(appBarHeight ?? TDeviceUtils.getAppBarHeight());
}
