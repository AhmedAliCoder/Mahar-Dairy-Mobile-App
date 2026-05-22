import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/shortdetail_animal_card.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/search_container.dart';
import 'package:mahar_dairy_farm/common/widgets/icon/notification_icon.dart';
import 'package:mahar_dairy_farm/common/widgets/layout/listview_layout.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class AdminAnimalScreen extends StatelessWidget {
  const AdminAnimalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TAppBar(
        title: "Manage Animal",
        actions: [
          TNotificationIcon(onPressed: () {}, iconColor: TColors.white),
          IconButton(onPressed: () {}, icon: const Icon(Icons.filter_list)),
        ],
      ),

      // ➕ Floating Button
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        child: const Icon(Icons.add),
      ),

      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(TSizes.md),
          child: Column(
            children: [
              // 🔍 Search Bar
              TSearchContainer(text: "Search animals..."),
              TSectionHeading(title: "Animals"),
              TListViewLayout(
                itemCount: 4,
                itemBuilder:
                    (context, index) => const ShortDetailAnimalCard(
                      image: "assets/cow/cow2.jpg",
                      breed: 'Cow',
                      animalType: 'Cow',
                      seller: "Meer Riaz Khan",
                      basePrice: '250,000',
                      gender: "female",
                      age: '2 Years',
                      weight: '250kg',
                      milk: '5 liter',
                      location: 'Nawabshah, Sindh, Pakistan',
                      status: 'Live',
                      aiPrice: '252,000',
                      aiHealth: 'Good',
                      auctionDuration: Duration(
                        hours: 0,
                        minutes: 5,
                        seconds: 30,
                      ),
                    ),
              ),

              const SizedBox(height: TSizes.spaceBtwSection),
            ],
          ),
        ),
      ),
    );
  }
}
