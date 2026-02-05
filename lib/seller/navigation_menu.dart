import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/seller/screens/seller_home_screen.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class SellerNavigationMenu extends StatefulWidget {
  const SellerNavigationMenu({super.key});

  @override
  State<SellerNavigationMenu> createState() => _SellerNavigationMenuState();
}

class _SellerNavigationMenuState extends State<SellerNavigationMenu> {
  int selectedIndex = 0;

  /// Replace these with your real seller screens
  final List<Widget> screens = const [
    SellerHomeScreen(),
    Placeholder(), // MyAnimalsScreen()
    Placeholder(), // AuctionScreen()
    Placeholder(), // PaymentsScreen()
    Placeholder(), // ProfileScreen()
  ];

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);

    return Scaffold(
      body: screens[selectedIndex],
      bottomNavigationBar: NavigationBar(
        height: 75,
        selectedIndex: selectedIndex,
        elevation: 0,
        onDestinationSelected: (value) {
          setState(() {
            selectedIndex = value;
          });
        },
        backgroundColor: darkMode ? TColors.black : Colors.white,
        indicatorColor:
            darkMode
                ? Colors.white.withOpacity(0.1)
                : Colors.black.withOpacity(0.08),

        destinations: const [
          /// Dashboard
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: "Home",
          ),

          /// Animals
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets),
            label: "Animals",
          ),

          /// Auctions
          NavigationDestination(
            icon: Icon(Icons.gavel_outlined),
            selectedIcon: Icon(Icons.gavel),
            label: "Auctions",
          ),

          /// Payments
          NavigationDestination(
            icon: Icon(Icons.shopping_bag),
            selectedIcon: Icon(Icons.shopping_bag_outlined),
            label: "Orders",
          ),

          /// Profile
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.settings),
            label: "Setting",
          ),
        ],
      ),
    );
  }
}
