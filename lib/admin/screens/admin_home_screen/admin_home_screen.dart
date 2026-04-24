import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/admin/screens/admin_home_screen/widges/admin_dashboard_cards.dart';
import 'package:online_cattle_mandi/admin/screens/admin_home_screen/widges/admin_quickaction_cards.dart';
import 'package:online_cattle_mandi/admin/screens/admin_home_screen/widges/recent_activity_card.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/header_container.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/search_container.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/curved_edges/curved_edges.dart';
import 'package:online_cattle_mandi/common/widgets/homeAppBar/home_appbar.dart';
import 'package:online_cattle_mandi/common/widgets/slider/promo_slider.dart';
import 'package:online_cattle_mandi/common/widgets/text/section_heading.dart';

import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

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
                height: 200,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// AppBar
                    const THomeAppBar(),
                    const SizedBox(height: TSizes.spaceBtwItems),

                    /// Search (Admin use: users, cattle, orders)
                    const TSearchContainer(
                      text: "Search users, cattle, auctions...",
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
                  /// DASHBOARD (Main Analytics)
                  const TSectionHeading(
                    title: "Dashboard",
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  const AdminDashboardCards(),

                  const SizedBox(height: TSizes.spaceBtwSection),

                  /// QUICK ACTIONS (Admin Controls)
                  const TSectionHeading(
                    title: "Quick Actions",
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  const AdminQuickActions(),

                  const SizedBox(height: TSizes.spaceBtwSection),

                  /// RECENT ACTIVITIES
                  const TSectionHeading(
                    title: "Recent Activities",
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  const RecentActivityList(),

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
