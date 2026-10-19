import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class TProfileMenu extends StatelessWidget {
  const TProfileMenu({
    super.key,
    required this.title,
    required this.value,
    this.onPressed,
    this.icon,
  });

  final VoidCallback? onPressed;
  final String title;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: TSizes.spaceBtwItems / 1.5,
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(
                title,
                style: Theme.of(context).textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              flex: 5,
              child: Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (icon != null || onPressed != null)
              Expanded(
                child: Icon(icon ?? Icons.keyboard_arrow_right, size: 18),
              ),
          ],
        ),
      ),
    );
  }
}
