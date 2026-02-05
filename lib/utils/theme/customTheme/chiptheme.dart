import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

class TChipTheme {
  TChipTheme._();

  static ChipThemeData lightChipThemeData = ChipThemeData(
    disabledColor: TColors.grey.withOpacity(0.4),
    labelStyle: const TextStyle(color: TColors.black),
    selectedColor: TColors.primaryColor,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    checkmarkColor: TColors.white,
  );

  static ChipThemeData darkChipThemeData = ChipThemeData(
    disabledColor: TColors.darkGrey.withOpacity(0.4),
    labelStyle: const TextStyle(color: TColors.white),
    selectedColor: TColors.primaryColor,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    checkmarkColor: TColors.white,
  );
}
