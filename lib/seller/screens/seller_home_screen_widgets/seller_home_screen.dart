import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/animals/shortdetail_animal_card.dart';
import 'package:online_cattle_mandi/common/widgets/catogery/rounded_categeries.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/header_container.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/search_container.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/curved_edges/curved_edges.dart';
import 'package:online_cattle_mandi/common/widgets/homeAppBar/home_appbar.dart';
import 'package:online_cattle_mandi/common/widgets/layout/listview_layout.dart';
import 'package:online_cattle_mandi/common/widgets/slider/promo_slider.dart';
import 'package:online_cattle_mandi/common/widgets/text/section_heading.dart';
import 'package:online_cattle_mandi/seller/screens/seller_home_screen_widgets/widgets/dashboard_screen.dart';
import 'package:online_cattle_mandi/seller/screens/seller_home_screen_widgets/widgets/quickaction_screen.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class SellerHomeScreen extends StatelessWidget {
  const SellerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            /// ================= HEADER =================
            TCurvedEdge(
              child: TPrimaryHeaderContainer(
                height: 580,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// AppBar
                    const THomeAppBar(),
                    const SizedBox(height: TSizes.spaceBtwItems),

                    /// Search Bar
                    const TSearchContainer(
                      text: "Search animals...",
                      backgroundColor: TColors.white,
                    ),
                    const SizedBox(height: TSizes.spaceBtwItems),

                    TSectionHeading(
                      title: "Features",
                      textColor: TColors.white,
                      showActionButton: false,
                      horizontalPadding: TSizes.md,
                    ),
                    const SizedBox(height: TSizes.spaceBtwItems),

                    ///Slider
                    TPromoSlider(
                      banners: [
                        "assets/buffalo/buffalo1.jpg",
                        "assets/cow/cow2.jpg",
                        "assets/goat/goat2.jpg",
                        "assets/sheep/sheep2.jpg",
                      ],
                    ),
                  ],
                ),
              ),
            ),

            /// ================= BODY =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TSizes.lg),
              child: Column(
                children: [
                  //Catogery
                  const TSectionHeading(
                    title: "All Catogery",
                    showActionButton: true,
                  ),
                  RoundedCategeries(),
                  const SizedBox(height: TSizes.spaceBtwItems),

                  /// DASHBOARD
                  const TSectionHeading(
                    title: "Dashboard",
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  DashboardScreen(),

                  const SizedBox(height: TSizes.spaceBtwItems),

                  /// QUICK ACTIONS
                  const TSectionHeading(
                    title: "Quick Action",
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  QuickActionScreen(),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  TSectionHeading(title: "Animals"),
                  TListViewLayout(
                    itemCount: 4,
                    itemBuilder:
                        (context, index) => const ShortDetailAnimalCard(
                          image: "assets/goat/goat1.jpg",
                          breed: 'Kamori Bakri',
                          animalType: 'Goat',
                          seller: "Meer Riaz Khan",
                          basePrice: '50,000',
                          gender: "female",
                          age: '2 Years',
                          weight: '50kg',
                          milk: '0.5 liter',
                          location: 'Nawabshah, Sindh, Pakistan',
                          status: 'Live',
                          aiPrice: '52,000',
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
          ],
        ),
      ),
    );
  }
}
