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
    return LayoutBuilder(
      builder: (context, constraints) {
        final labelStyle = Theme.of(context).textTheme.headlineSmall;
        var priceStyle =
            isLarge
                ? Theme.of(context).textTheme.headlineMedium!
                : Theme.of(context).textTheme.bodyMedium!;
        if (lineThrough) {
          priceStyle = priceStyle.copyWith(
            decoration: TextDecoration.lineThrough,
          );
        }
        if (constraints.maxWidth < 240) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: labelStyle, softWrap: true),
              Text(price, style: priceStyle, softWrap: true),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(child: Text(label, style: labelStyle, softWrap: true)),
            const SizedBox(width: TSizes.sm),
            Flexible(child: Text(price, style: priceStyle, softWrap: true)),
          ],
        );
      },
    );
  }
}
