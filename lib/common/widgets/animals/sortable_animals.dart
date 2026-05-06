import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/animals/shortdetail_animal_card.dart';
import 'package:online_cattle_mandi/common/widgets/layout/listview_layout.dart';
import 'package:online_cattle_mandi/common/widgets/text/section_heading.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class TSortableAnimals extends StatelessWidget {
  const TSortableAnimals({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DropdownButtonFormField(
          decoration: InputDecoration(
            labelText: "Select Option",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TSizes.borderRadiusMd),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TSizes.borderRadiusMd),
              borderSide: BorderSide(
                color: TColors.primaryColor,
                width: 2,
              ), // normal border
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(TSizes.borderRadiusMd),
              borderSide: BorderSide(
                color: TColors.secondaryColor,
                width: 2,
              ), // focus border
            ),
            prefixIcon: const Icon(Icons.sort),
          ),
          items:
              [
                    "Live",
                    "Buffalo",
                    "Cow",
                    "Goat",
                    "Sheep",
                    "Higher Price",
                    "Lower Price",
                  ]
                  .map(
                    (option) =>
                        DropdownMenuItem(value: option, child: Text(option)),
                  )
                  .toList(),
          onChanged: (value) {},
        ),
        const SizedBox(height: TSizes.spaceBtwItems),
        TSectionHeading(title: "Animals", showActionButton: false),
        const SizedBox(height: TSizes.spaceBtwItems / 2),
        TListViewLayout(
          //mainAxisExtent: 300,
          itemCount: 10,
          itemBuilder:
              (context, index) => const ShortDetailAnimalCard(
                image: "assets/goat/goat2.jpg",
                breed: 'Kamori Bakri',
                animalType: 'Goat',
                seller: "Meer Riaz Khan",
                basePrice: '50,000',
                gender: "female",
                age: '2 Years',
                weight: '30kg',
                milk: '0.5 liter',
                location: 'Nawabshah,Sindh,Pakistan',
                status: 'Live',
                aiPrice: '52,000',
                aiHealth: 'Good',
                auctionDuration: Duration(hours: 0, minutes: 5, seconds: 30),
              ),
        ),
      ],
    );
  }
}
