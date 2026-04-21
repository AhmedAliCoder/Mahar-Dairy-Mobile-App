import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/search_container.dart';
import 'package:online_cattle_mandi/common/widgets/icon/notification_icon.dart';
import 'package:online_cattle_mandi/common/widgets/layout/listview_layout.dart';
import 'package:online_cattle_mandi/seller/screens/seller_chat_screen/widget/chat_tile.dart';
import 'package:online_cattle_mandi/seller/screens/seller_chat_screen/widget/tabchip.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class SellerChatScreen extends StatelessWidget {
  const SellerChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: TAppBar(
        appBarHeight: TSizes.appBarHeight,
        title: Text(
          "Chat",
          style: textTheme.headlineMedium?.copyWith(color: TColors.white),
        ),
        backgroundColor: TColors.primaryColor,
        actions: [
          TNotificationIcon(onPressed: () {}, iconColor: TColors.white),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            /// 🔍 Search Bar
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: const TSearchContainer(
                text: "Search...",
                backgroundColor: TColors.white,
              ),
            ),

            /// 🔘 Tabs
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: const [
                  TabChip(text: "All", active: true),
                  TabChip(text: "Unread"),
                  TabChip(text: "Favorites"),
                  TabChip(text: "Groups"),
                ],
              ),
            ),

            const SizedBox(height: 10),
            TListViewLayout(
              itemCount: 15,
              itemBuilder:
                  (context, index) => const ChatTile(
                    name: "Masood Wapari",
                    message:
                        "Shaheed Benazir Bhutto University, Shaheed Benazirabad",
                    time: "6:00 AM",
                  ),
            ),
          ],
        ),
      ),

      /// ➕ Floating Button
      floatingActionButton: FloatingActionButton(
        backgroundColor: TColors.primaryColor,
        onPressed: () {},
        child: const Icon(Icons.add),
      ),
    );
  }
}
