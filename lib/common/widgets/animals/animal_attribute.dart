import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class AnimalAttribute extends StatelessWidget {
  final IconData icon;
  final String text;
  final String title;

  const AnimalAttribute({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: TSizes.iconXs * 1.2, color: TColors.black),
        const SizedBox(width: TSizes.xs),
        Text("$title : $text", style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}
