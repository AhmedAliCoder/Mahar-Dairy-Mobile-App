import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class TTabBar extends StatelessWidget implements PreferredSizeWidget {
  const TTabBar({super.key, required this.tabs});
  final List<Widget> tabs;

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);

    return Material(
      // Material add karne se background solid ho jata hai
      color: dark ? TColors.black : TColors.white,
      child: Container(
        height: 50,
        //alignment: Alignment.centerLeft,
        child: TabBar(
          tabs: tabs,
          isScrollable: true,
          indicatorColor: TColors.primaryColor, // Indicator color update
          indicator: UnderlineTabIndicator(
            borderSide: BorderSide(width: 3, color: TColors.primaryColor),
          ),
          unselectedLabelColor: TColors.darkGrey,
          labelColor: TColors.primaryColor,
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(48);
}
