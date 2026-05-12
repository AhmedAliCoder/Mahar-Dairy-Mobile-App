import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class TCheckedBoxTheme {
  TCheckedBoxTheme._(); // Private constructor to prevent instantiation

  static CheckboxThemeData lightCheckedBoxTheme = CheckboxThemeData(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    checkColor: WidgetStateProperty.resolveWith<Color>((
      Set<WidgetState> states,
    ) {
      if (states.contains(WidgetState.selected)) {
        return Colors.white;
      }
      return Colors.black;
    }),
    fillColor: WidgetStateProperty.resolveWith<Color>((
      Set<WidgetState> states,
    ) {
      if (states.contains(WidgetState.selected)) {
        return TColors.primaryColor;
      }
      return Colors.transparent; // Fixed typo: 'Transparent' → 'transparent'
    }),
  );

  static CheckboxThemeData darkCheckedBoxTheme = CheckboxThemeData(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    checkColor: WidgetStateProperty.resolveWith<Color>((
      Set<WidgetState> states,
    ) {
      if (states.contains(WidgetState.selected)) {
        return Colors.white;
      }
      return Colors.black;
    }),
    fillColor: WidgetStateProperty.resolveWith<Color>((
      Set<WidgetState> states,
    ) {
      if (states.contains(WidgetState.selected)) {
        return TColors.primaryColor;
      }
      return Colors.transparent;
    }),
  );
}
