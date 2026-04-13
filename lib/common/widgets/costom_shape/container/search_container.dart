import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';
import 'package:online_cattle_mandi/utils/device/device_helper.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class TSearchContainer extends StatelessWidget {
  const TSearchContainer({
    super.key,
    required this.text,
    this.icon = Icons.search,
    this.showBorder = true,
    this.onTap,
    this.backgroundColor,
  });

  final String text;
  final IconData? icon;
  final bool showBorder;
  final VoidCallback? onTap;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final isDark = THelperFunctions.isDarkMode(context);

    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TSizes.xs),
        child: Container(
          width: TDeviceUtils.getScreenWidth(context),
          padding: const EdgeInsets.all(TSizes.md),
          decoration: BoxDecoration(
            color: backgroundColor ?? (isDark ? TColors.dark : TColors.light),
            borderRadius: BorderRadius.circular(TSizes.borderRadiusLg),
            border:
                showBorder
                    ? Border.all(
                      color: isDark ? TColors.darkGrey : TColors.grey,
                    )
                    : null,
          ),
          child: Row(
            children: [
              Icon(icon, color: TColors.grey),
              const SizedBox(width: TSizes.spaceBtwItems),
              Text(
                text,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: TColors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
