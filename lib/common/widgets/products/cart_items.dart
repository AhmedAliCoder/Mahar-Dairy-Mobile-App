import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/products/cart_item.dart';
import 'package:online_cattle_mandi/common/widgets/products/product_quantity_add_and_remove.dart';
import 'package:online_cattle_mandi/common/widgets/text/product_price_text.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class TCartItems extends StatelessWidget {
  const TCartItems({super.key, this.showAddRemoveButton = true});

  final bool showAddRemoveButton;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: 10,
      shrinkWrap: true,
      separatorBuilder:
          (_, __) => const SizedBox(height: TSizes.spaceBtwSection),
      itemBuilder:
          (_, __) => Column(
            children: [
              const TCartItem(),
              if (showAddRemoveButton)
                const SizedBox(height: TSizes.spaceBtwItems),
              if (showAddRemoveButton)
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        //Extra Space
                        SizedBox(width: 70),
                        //Add Remove Button
                        TProductQuantityWithAddAndRemoveButton(),
                      ],
                    ),
                    //Total Price Of Product
                    AnimalBasePriceText(price: "25600"),
                  ],
                ),
            ],
          ),
    );
  }
}
