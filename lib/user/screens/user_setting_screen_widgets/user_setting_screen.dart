import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/user/screens/user_setting_screen_widgets/widgets/setting_menu_tile.dart';
import 'package:mahar_dairy_farm/user/screens/user_setting_screen_widgets/widgets/user_profile_tile.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/header_container.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/curved_edges/curved_edges.dart';
import 'package:mahar_dairy_farm/common/widgets/profile/profile_screen.dart';
import 'package:mahar_dairy_farm/common/widgets/theme_mode_setting_tile.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';
import 'package:mahar_dairy_farm/user/screens/notification/notification_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_order_screen_widgets/user_order_screen.dart';

class UserSettingsScreen extends StatelessWidget {
  const UserSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ================= HEADER =================
            TCurvedEdge(
              child: TPrimaryHeaderContainer(
                height: 250,
                child: Column(
                  children: [
                    TAppBar(title: "Setting"),

                    TUserProfileTile(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProfileScreen(),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: TSizes.spaceBtwSection),
                  ],
                ),
              ),
            ),

            // ================= BODY =================
            Padding(
              padding: const EdgeInsets.all(TSizes.defaultSpace),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  //  1. CATTLE & AUCTION
                  const TSectionHeading(
                    title: "Cattle & Auction",
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),

                  TSettingMenuTile(
                    icon: Icons.pets,
                    title: "My Cattle",
                    subTitle: "My-listing management is not available yet",
                  ),

                  TSettingMenuTile(
                    icon: Icons.add,
                    title: "Add Cattle",
                    subTitle: "Upload animal for sale",
                    onTap:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AddAnimalScreen(),
                          ),
                        ),
                  ),

                  TSettingMenuTile(
                    icon: Icons.gavel,
                    title: "Auctions",
                    subTitle: "Auction listing management is not available yet",
                  ),

                  TSettingMenuTile(
                    icon: Icons.history,
                    title: "Auction History",
                    subTitle: "Auction history is not available yet",
                  ),

                  TSettingMenuTile(
                    icon: Icons.shopping_cart,
                    title: "Orders ",
                    subTitle: "Manage customer orders",
                    onTap:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UserOrderScreen(),
                          ),
                        ),
                  ),

                  const SizedBox(height: TSizes.spaceBtwSection),

                  // 2. SMART FEATURES & FINANCE
                  const TSectionHeading(
                    title: "Features & Finance",
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  TSettingMenuTile(
                    icon: Icons.chat,
                    title: "Chat System",
                    subTitle: "Messaging is not available yet",
                  ),

                  TSettingMenuTile(
                    icon: Icons.bar_chart,
                    title: "Analytics Dashboard",
                    subTitle: "Sales reporting is not available yet",
                  ),

                  TSettingMenuTile(
                    icon: Icons.account_balance_wallet,
                    title: "Earnings",
                    subTitle: "Payouts are not available yet",
                  ),

                  TSettingMenuTile(
                    icon: Icons.star,
                    title: "Ratings & Reviews",
                    subTitle: "Ratings and reviews are not available yet",
                  ),

                  TSettingMenuTile(
                    icon: Icons.notifications,
                    title: "Notifications",
                    subTitle: "Notifications are not available yet",
                    onTap:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NotificationScreen(),
                          ),
                        ),
                  ),

                  const SizedBox(height: TSizes.spaceBtwSection),

                  //  3. APP SETTINGS & SECURITY
                  const TSectionHeading(
                    title: "App Settings & Security",
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),

                  TSettingMenuTile(
                    icon: Icons.person,
                    title: "Profile",
                    subTitle: "View your account details",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      );
                    },
                  ),

                  const ThemeModeSettingTile(),

                  TSettingMenuTile(
                    icon: Icons.lock,
                    title: "Security",
                    subTitle: "Password changes require email recovery",
                  ),

                  TSettingMenuTile(
                    icon: Icons.location_on,
                    title: "Location & Delivery",
                    subTitle: "Delivery preferences are not available yet",
                  ),

                  TSettingMenuTile(
                    icon: Icons.help_outline,
                    title: "Help & Support",
                    subTitle: "Support information is not configured yet",
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TColors.primaryColor,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () async {
                        await AuthenticationRepository.instance.logout();
                        if (!context.mounted) return;
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                          (_) => false,
                        );
                      },
                      child: Text(
                        "LOGOUT",
                        style: textTheme.headlineSmall?.copyWith(
                          color: TColors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
