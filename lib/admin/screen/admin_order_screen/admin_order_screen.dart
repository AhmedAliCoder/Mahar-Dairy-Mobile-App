import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/buyer/screens/buyer_order_screen_widgets/widgets/buyer_order_dashboard_screen.dart';
import 'package:mahar_dairy_farm/buyer/screens/buyer_order_screen_widgets/widgets/buyer_order_list.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/tabbar.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/search_container.dart';
import 'package:mahar_dairy_farm/common/widgets/icon/notification_icon.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class AdminOrderScreen extends StatelessWidget {
  const AdminOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 7,
      child: Scaffold(
        backgroundColor:
            THelperFunctions.isDarkMode(context)
                ? TColors.black
                : Colors.grey[100],

        // 🔝 TOP APP BAR
        appBar: TAppBar(
          backgroundColor: TColors.primaryColor,
          title: "Order",
          actions: [
            TNotificationIcon(onPressed: () {}, iconColor: TColors.white),
          ],
        ),

        // 📦 BODY
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverAppBar(
                automaticallyImplyLeading: false,
                pinned: true,
                floating: false,
                backgroundColor: TColors.white,
                expandedHeight: 320,

                flexibleSpace: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: TSizes.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: TSizes.spaceBtwItems),

                        // 🔍 SEARCH BAR
                        const TSearchContainer(
                          text: "Search in Orders",
                          showBorder: true,
                        ),

                        const SizedBox(height: TSizes.spaceBtwItems),

                        // 📊 DASHBOARD TITLE
                        const TSectionHeading(
                          title: "Dashboard",
                          showActionButton: false,
                        ),

                        const SizedBox(height: TSizes.spaceBtwItems / 2),

                        // 📊 DASHBOARD
                        SellerOrderDashboardScreen(),

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),

                // 📌 TAB BAR
                bottom: const TTabBar(
                  tabs: [
                    Tab(text: "All"),
                    Tab(text: "Pending"),
                    Tab(text: "Approved"),
                    Tab(text: "Dispatched"),
                    Tab(text: "Delivered"),
                    Tab(text: "Cancelled"),
                    Tab(text: "Returned"),
                  ],
                ),
              ),
            ];
          },

          // 📋 TAB CONTENT
          body: const TabBarView(
            children: [
              CattleOrderList(),
              CattleOrderList(),
              CattleOrderList(),
              CattleOrderList(),
              CattleOrderList(),
              CattleOrderList(),
              CattleOrderList(),
            ],
          ),
        ),
      ),
    );
  }
}
