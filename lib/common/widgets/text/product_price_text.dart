import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class AnimalBasePriceText extends StatelessWidget {
  const AnimalBasePriceText({
    super.key,
    required this.price,
    this.label = 'Price: ',
    this.isLarge = false,
    this.lineThrough = false,
  });

  final String price;
  final String label;
  final bool isLarge, lineThrough;

  @override
  Widget build(BuildContext context) {
    TextStyle style =
        isLarge
            ? Theme.of(context).textTheme.headlineMedium!
            : Theme.of(context).textTheme.titleLarge!;

    if (lineThrough) {
      style = style.copyWith(decoration: TextDecoration.lineThrough);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label, style: Theme.of(context).textTheme.headlineSmall),
        SizedBox(width: TSizes.md),
        Text(price, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
