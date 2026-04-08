import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class TMoreOptionsIcon extends StatelessWidget {
  const TMoreOptionsIcon({super.key, required this.iconColor});

  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, size: TSizes.iconLg, color: iconColor),

      itemBuilder:
          (context) => [
            const PopupMenuItem(value: "profile", child: Text("Profile")),
            const PopupMenuItem(value: "settings", child: Text("Settings")),
            const PopupMenuItem(value: "logout", child: Text("Logout")),
          ],

      onSelected: (value) {
        if (value == "profile") {
        } else if (value == "settings") {
        } else if (value == "logout") {}
      },
    );
  }
}
