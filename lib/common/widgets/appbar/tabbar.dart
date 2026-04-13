import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

class TTabBar extends StatelessWidget implements PreferredSizeWidget {
  const TTabBar({super.key, required this.tabs});
  final List<Widget> tabs;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      alignment: Alignment.centerLeft,
      child: TabBar(
        tabs: tabs,
        isScrollable: true,
        indicatorColor: TColors.white,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(width: 3, color: TColors.primaryColor),
        ),
        unselectedLabelColor: TColors.darkGrey,
        labelColor: TColors.primaryColor,
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(48);
}
