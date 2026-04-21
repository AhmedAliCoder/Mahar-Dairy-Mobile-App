import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

/// 🔘 Tab Chip
class TabChip extends StatelessWidget {
  final String text;
  final bool active;

  const TabChip({super.key, required this.text, this.active = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: active ? TColors.primaryColor : TColors.secondaryColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: Text(
          text,
          style: TextStyle(color: active ? TColors.white : TColors.black),
        ),
      ),
    );
  }
}
