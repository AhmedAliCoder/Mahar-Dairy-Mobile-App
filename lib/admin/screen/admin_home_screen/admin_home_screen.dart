import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_home_screen/widgets/admin_dashboard.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_home_screen/widgets/admin_management.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_home_screen/widgets/admin_quickaction.dart';
import 'package:mahar_dairy_farm/animals/shortdetail_animal_card.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/header_container.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/curved_edges/curved_edges.dart';
import 'package:mahar_dairy_farm/common/widgets/homeAppBar/home_appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/search_container.dart';
import 'package:mahar_dairy_farm/common/widgets/layout/listview_layout.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

// Admin Widgets (you can replace with your actual ones)

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            /// ================= HEADER =================
            TCurvedEdge(
              child: TPrimaryHeaderContainer(
                height: 200,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// AppBar
                    const HomeAppBar(),

                    const SizedBox(height: TSizes.spaceBtwItems),

                    /// Search Bar
                    const TSearchContainer(
                      text: "Search users, animals, orders...",
                      backgroundColor: TColors.white,
                    ),

                    const SizedBox(height: TSizes.spaceBtwItems),
                  ],
                ),
              ),
            ),

            /// ================= BODY =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TSizes.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: TSizes.spaceBtwItems),

                  /// DASHBOARD
                  const TSectionHeading(
                    title: "Dashboard",
                    showActionButton: false,
                  ),

                  const SizedBox(height: TSizes.spaceBtwItems),

                  const AdminDashboard(),
                  const SizedBox(height: TSizes.spaceBtwItems),

                  /// QUICK ACTIONS
                  const TSectionHeading(
                    title: "Quick Actions",
                    showActionButton: false,
                  ),

                  const SizedBox(height: TSizes.spaceBtwItems),

                  const AdminQuickAction(),
                  const SizedBox(height: TSizes.spaceBtwItems),

                  /// MANAGEMENT SECTION
                  const TSectionHeading(
                    title: "Management",
                    showActionButton: false,
                  ),

                  const SizedBox(height: TSizes.spaceBtwItems),

                  /// Example Cards (Users, Animals, Orders)
                  Column(
                    children: [
                      AdminManagement(
                        icon: Icons.people,
                        title: "Users Management",
                        subtitle: "Manage buyers & sellers",
                        color: Colors.blue,
                        onTap: () {
                          print("Users tapped");
                        },
                      ),

                      const SizedBox(height: 10),

                      AdminManagement(
                        icon: Icons.pets,
                        title: "Animals Management",
                        subtitle: "Approve & monitor listings",
                        color: Colors.green,
                        onTap: () {},
                      ),

                      const SizedBox(height: 10),

                      AdminManagement(
                        icon: Icons.shopping_cart,
                        title: "Orders",
                        subtitle: "Track all transactions",
                        color: Colors.orange,
                        onTap: () {},
                      ),
                    ],
                  ),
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
          ],
        ),
      ),
    );
  }
}
