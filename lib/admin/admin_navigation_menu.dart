import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_animal_screen/admin_animal_screen.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_auction_screen/admin_auction_screen.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_home_screen/admin_home_screen.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_setting_screen/admin_setting_screen.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_order_screen/admin_order_screen.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class AdminNavigationMenu extends StatefulWidget {
  const AdminNavigationMenu({super.key});

  @override
  State<AdminNavigationMenu> createState() => _AdminNavigationMenuState();
}

class _AdminNavigationMenuState extends State<AdminNavigationMenu> {
  int selectedIndex = 0;

  final List<Widget> screens = const [
    AdminHomeScreen(),
    AdminAnimalScreen(),
    AdminAuctionScreen(),
    AdminOrderScreen(),
    AdminSettingScreen(),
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
              icon: Icon(Icons.pets, color: Colors.white),
              selectedIcon: Icon(Icons.pets, color: Colors.green),
              label: "Animal",
            ),
            NavigationDestination(
              icon: Icon(Icons.gavel, color: Colors.white),
              selectedIcon: Icon(Icons.gavel, color: Colors.green),
              label: "Auction",
            ),
            NavigationDestination(
              icon: Icon(Icons.local_shipping, color: Colors.white),
              selectedIcon: Icon(Icons.local_shipping, color: Colors.green),
              label: "Order",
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
