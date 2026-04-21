import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/seller/screens/product_details/cattle_detail_screen.dart';
import 'package:online_cattle_mandi/seller/screens/seller_auction_screen_widgets/seller_auction_screen.dart';
import 'package:online_cattle_mandi/seller/screens/seller_chat_screen/seller_chat_screen.dart';
import 'package:online_cattle_mandi/seller/screens/seller_home_screen_widgets/seller_home_screen.dart';
import 'package:online_cattle_mandi/seller/screens/seller_order_screen_widgets/selller_order_screen.dart';
import 'package:online_cattle_mandi/seller/screens/seller_setting_screen_widgets/seller_setting_screen.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class SellerNavigationMenu extends StatefulWidget {
  const SellerNavigationMenu({super.key});

  @override
  State<SellerNavigationMenu> createState() => _SellerNavigationMenuState();
}

class _SellerNavigationMenuState extends State<SellerNavigationMenu> {
  int selectedIndex = 0;

  final List<Widget> screens = const [
    SellerHomeScreen(),
    SellerOrderScreen(),
    SellerAuctionScreen(),
    SellerChatScreen(),
    SellerSettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);

    return Scaffold(
      body: screens[selectedIndex],

      bottomNavigationBar: ClipRRect(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(TSizes.lg),
          topRight: Radius.circular(TSizes.lg),
        ),
        child: NavigationBar(
          height: 70,
          selectedIndex: selectedIndex,
          elevation: 8,
          backgroundColor: TColors.primaryColor,
          indicatorColor: darkMode ? TColors.black : TColors.white,

          onDestinationSelected: (value) {
            setState(() {
              selectedIndex = value;
            });
          },

          // Text color always white
          labelTextStyle: MaterialStateProperty.all(
            const TextStyle(color: Colors.white),
          ),

          destinations: [
            NavigationDestination(
              icon: Icon(Icons.home, color: Colors.white),
              selectedIcon: Icon(Icons.home, color: Colors.green),
              label: "Home",
            ),
            NavigationDestination(
              icon: Icon(Icons.local_shipping, color: Colors.white),
              selectedIcon: Icon(Icons.local_shipping, color: Colors.green),
              label: "Order",
            ),
            NavigationDestination(
              icon: Icon(Icons.gavel, color: Colors.white),
              selectedIcon: Icon(Icons.gavel, color: Colors.green),
              label: "Auction",
            ),
            NavigationDestination(
              icon: Icon(Icons.chat, color: Colors.white),
              selectedIcon: Icon(Icons.chat, color: Colors.green),
              label: "Chat",
            ),
            NavigationDestination(
              icon: Icon(Icons.settings, color: Colors.white),
              selectedIcon: Icon(Icons.settings, color: Colors.green),
              label: "Setting",
            ),
          ],
        ),
      ),
    );
  }
}
