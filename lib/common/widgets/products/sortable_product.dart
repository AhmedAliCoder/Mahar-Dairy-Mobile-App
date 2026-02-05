import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/layout/gridview_layout.dart';
import 'package:online_cattle_mandi/common/widgets/products/product_card_vertical.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class TSortableProducts extends StatelessWidget {
  const TSortableProducts({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DropdownButtonFormField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.sort)),
          items:
              [
                    "Name",
                    "Higher Price",
                    "Lower Price",
                    "Sale",
                    "Newest",
                    "Popularity",
                  ]
                  .map(
                    (option) =>
                        DropdownMenuItem(value: option, child: Text(option)),
                  )
                  .toList(),
          onChanged: (value) {},
        ),
        const SizedBox(height: TSizes.spaceBtwSection),
        TGridLayout(
          itemCount: 10,
          itemBuilder: (context, index) => const TProductCardVertical(),
        ),
      ],
    );
  }
}
