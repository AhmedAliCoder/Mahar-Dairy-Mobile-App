import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class TTabBar extends StatelessWidget implements PreferredSizeWidget {
  const TTabBar({super.key, required this.tabs});
  final List<Widget> tabs;

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);
    return TabBar(
      tabs: tabs,
      padding: EdgeInsets.zero,
      indicatorPadding: EdgeInsets.zero,
      isScrollable: true,
      indicatorColor: TColors.primaryColor,
      unselectedLabelColor: TColors.darkGrey,
      labelColor: dark ? TColors.white : TColors.primaryColor,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(0);
}
