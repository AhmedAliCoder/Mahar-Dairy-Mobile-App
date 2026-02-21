import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/tabbar.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/search_container.dart';
import 'package:online_cattle_mandi/common/widgets/icon/notification_icon.dart';
import 'package:online_cattle_mandi/common/widgets/text/section_heading.dart';
import 'package:online_cattle_mandi/seller/screens/seller_order_screen_widgets/widgets/seller_order_dashboard_screen.dart';
import 'package:online_cattle_mandi/seller/screens/seller_order_screen_widgets/widgets/seller_order_list.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class SellerOrderScreen extends StatelessWidget {
  const SellerOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 7,
      child: Scaffold(
        appBar: TAppBar(
          backgroundColor: TColors.primaryColor,
          title: Text(
            "Store",
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(color: TColors.white),
          ),
          actions: [
            TNotificationIcon(onPressed: () {}, iconColor: TColors.white),
          ],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              /// AppBar
              SliverAppBar(
                automaticallyImplyLeading: false,
                pinned: true,
                floating: false,
                expandedHeight: 310,
                backgroundColor:
                    THelperFunctions.isDarkMode(context)
                        ? TColors.black
                        : TColors.white,
                flexibleSpace: ListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: TSizes.md),
                      child: Column(
                        children: [
                          //Search Bar
                          const SizedBox(height: TSizes.spaceBtwItems),
                          const TSearchContainer(
                            text: "Search in Store",
                            showBorder: true,
                            showBackground: false,
                          ),
                          const SizedBox(height: TSizes.spaceBtwItems),
                          TSectionHeading(
                            title: "Dashboard",
                            showActionButton: false,
                          ),
                          const SizedBox(height: TSizes.spaceBtwItems / 2),
                          SellerOrderDashboardScreen(),
                        ],
                      ),
                    ),
                  ],
                ),
                bottom: const TTabBar(
                  tabs: [
                    Tab(child: Text("All")),
                    Tab(child: Text("Pending")),
                    Tab(child: Text("Approved")),
                    Tab(child: Text("Dispatched")),
                    Tab(child: Text("Delivered")),
                    Tab(child: Text("Cancelled")),
                    Tab(child: Text("Returned")),
                  ],
                ),
              ),
            ];
          },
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
