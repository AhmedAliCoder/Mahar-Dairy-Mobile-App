import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/header_container.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/curved_edges/curved_edges.dart';
import 'package:online_cattle_mandi/common/widgets/profile/profile_screen.dart';
import 'package:online_cattle_mandi/common/widgets/text/section_heading.dart';
import 'package:online_cattle_mandi/seller/screens/seller_setting_screen_widgets/widgets/setting_menu_tile.dart';
import 'package:online_cattle_mandi/seller/screens/seller_setting_screen_widgets/widgets/user_profile_tile.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class SellerSettingsScreen extends StatefulWidget {
  const SellerSettingsScreen({super.key});

  @override
  State<SellerSettingsScreen> createState() => _SellerSettingsScreenState();
}

class _SellerSettingsScreenState extends State<SellerSettingsScreen> {
  bool autoBidding = false;
  bool healthMonitoring = true;
  bool pricePrediction = true;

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
                    TAppBar(
                      title: Text(
                        "Setting",
                        style: Theme.of(
                          context,
                        ).textTheme.headlineMedium!.apply(color: TColors.white),
                      ),
                    ),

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
                    subTitle: "Manage your livestock",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.add,
                    title: "Add Cattle",
                    subTitle: "Upload animal for sale",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.gavel,
                    title: "Auctions",
                    subTitle: "Manage active auctions",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.history,
                    title: "Auction History",
                    subTitle: "View past auctions",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.shopping_cart,
                    title: "Orders ",
                    subTitle: "Manage customer orders",
                    onTap: () {},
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
                    subTitle: "Buyer & seller chat",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.bar_chart,
                    title: "Analytics Dashboard",
                    subTitle: "Sales performance stats",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.account_balance_wallet,
                    title: "Earnings",
                    subTitle: "View income & profit",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.star,
                    title: "Ratings & Reviews",
                    subTitle: "Customer feedback",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.notifications,
                    title: "Notifications",
                    subTitle: "Alerts & updates",
                    onTap: () {},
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
                    subTitle: "Manage your account",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.settings,
                    title: "App Settings",
                    subTitle: "Dark mode, sync, preferences",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.lock,
                    title: "Security",
                    subTitle: "Password, OTP, verification",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.location_on,
                    title: "Location & Delivery",
                    subTitle: "Set delivery preferences",
                    onTap: () {},
                  ),

                  TSettingMenuTile(
                    icon: Icons.help_outline,
                    title: "Help & Support",
                    subTitle: "FAQs and support center",
                    onTap: () {},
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
                      onPressed: () {
                        // logout logic here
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
