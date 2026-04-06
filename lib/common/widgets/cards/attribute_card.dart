import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/styles/shadow.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class AttributeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const AttributeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: TColors.white,
        border: Border.all(color: TColors.primaryColor, width: 3),
        borderRadius: BorderRadius.circular(TSizes.borderRadiusLg),
        boxShadow: [TShadowStyle.verticalProductShadow],
      ),
      padding: const EdgeInsets.all(TSizes.sm),
      child: Row(
        children: [
          Icon(icon, color: TColors.primaryColor, size: TSizes.iconMd),
          const SizedBox(width: TSizes.sm),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: TColors.grey),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: TColors.black,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
