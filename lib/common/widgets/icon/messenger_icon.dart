import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class TMessageIcon extends StatelessWidget {
  const TMessageIcon({super.key, required this.iconColor});

  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => Placeholder()),
        );
      },
      icon: Icon(Icons.message, size: TSizes.iconLg, color: iconColor),
    );
  }
}
