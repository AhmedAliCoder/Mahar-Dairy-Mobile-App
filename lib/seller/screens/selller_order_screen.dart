import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/tabbar.dart';
import 'package:online_cattle_mandi/common/widgets/cards/quickActionCard.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/search_container.dart';
import 'package:online_cattle_mandi/common/widgets/icon/notification_icon.dart';
import 'package:online_cattle_mandi/common/widgets/layout/gridview_layout.dart';
import 'package:online_cattle_mandi/common/widgets/text/section_heading.dart';
import 'package:online_cattle_mandi/seller/screens/seller_home_screen_widgets/dashboard_screen.dart';
import 'package:online_cattle_mandi/seller/screens/seller_home_screen_widgets/quickaction_screen.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class SellerOrderScreen extends StatelessWidget {
  const SellerOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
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
                expandedHeight: 170,
                backgroundColor:
                    THelperFunctions.isDarkMode(context)
                        ? TColors.black
                        : TColors.white,
                flexibleSpace: ListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    //Search Bar
                    const SizedBox(height: TSizes.spaceBtwItems / 2),
                    const TSearchContainer(
                      text: "Search in Store",
                      showBorder: true,
                      showBackground: false,
                    ),
                    QuickActionScreen(),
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
              CattleOrderList(),
            ],
          ),
        ),
      ),
    );
  }
}

class CattleOrderList extends StatelessWidget {
  const CattleOrderList({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.shade300,
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// Top Row
              Row(
                children: [
                  Container(
                    height: 65,
                    width: 65,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.green.shade50,
                    ),
                    child: const Icon(
                      Icons.agriculture,
                      size: 35,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          "Sahiwal Cow",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Order ID: #CT20250045",
                          style: TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Price: Rs. 180,000",
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          "Pending",
                          style: TextStyle(fontSize: 12, color: Colors.orange),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        "12 Feb 2026",
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 18),

              /// Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade800,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text("View Details"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text("Track Delivery"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
