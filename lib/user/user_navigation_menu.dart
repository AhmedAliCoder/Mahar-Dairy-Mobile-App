import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/user/screens/user_auction_screen_widgets/user_auction_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/user_chat_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_home_screen_widgets/user_home_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_order_screen_widgets/user_order_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_setting_screen_widgets/user_setting_screen.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class UserNavigationMenu extends StatefulWidget {
  const UserNavigationMenu({super.key, this.initialSelectedIndex = 0});

  final int initialSelectedIndex;

  @override
  State<UserNavigationMenu> createState() => _UserNavigationMenuState();
}

class _UserNavigationMenuState extends State<UserNavigationMenu> {
  late int selectedIndex;

  late final List<Widget> screens = [
    UserHomeScreen(onNavigate: _selectScreen),
    UserOrderScreen(),
    UserAuctionScreen(),
    UserChatScreen(),
    UserSettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    selectedIndex = widget.initialSelectedIndex;
  }

  void _selectScreen(int index) {
    setState(() => selectedIndex = index);
  }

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
              label: "Settings",
            ),
          ],
        ),
      ),
    );
  }
}
