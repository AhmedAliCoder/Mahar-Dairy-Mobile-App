import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class CurrentBidPriceText extends StatelessWidget {
  const CurrentBidPriceText({
    super.key,
    required this.currentBid,
    this.isLarge = false,
    this.lineThrough = false,
  });

  final String currentBid;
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
        Text("Current Bid: ", style: Theme.of(context).textTheme.headlineSmall),
        SizedBox(width: TSizes.md),
        Text(currentBid, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
