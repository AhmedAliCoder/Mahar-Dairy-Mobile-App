import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_order_screen/admin_order_screen.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/header_container.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/curved_edges/curved_edges.dart';
import 'package:mahar_dairy_farm/common/widgets/profile/profile_screen.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/common/widgets/theme_mode_setting_tile.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/user/screens/notification/notification_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/user_chat_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_setting_screen_widgets/widgets/setting_menu_tile.dart';
import 'package:mahar_dairy_farm/user/screens/user_setting_screen_widgets/widgets/user_profile_tile.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class AdminSettingScreen extends StatelessWidget {
  const AdminSettingScreen({super.key});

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
                height: 210,
                child: Column(
                  children: [
                    const TAppBar(
                      backgroundColor: Colors.transparent,
                      title: "Setting",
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
                  // 1. CATTLE & AUCTION
                  const TSectionHeading(
                    title: "Cattle & Auction",
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),

                  TSettingMenuTile(
                    icon: Icons.pets,
                    title: "Animal Listings",
                    subTitle: "Open animal management from the navigation bar",
                  ),

                  TSettingMenuTile(
                    icon: Icons.add,
                    title: "Add Cattle",
                    subTitle: "Upload animal for sale",
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AddAnimalScreen(),
                      ),
                    ),
                  ),

                  TSettingMenuTile(
                    icon: Icons.shopping_cart,
                    title: "Orders Management",
                    subTitle: "Manage and fulfill customer orders",
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminOrderScreen(),
                      ),
                    ),
                  ),

                  const SizedBox(height: TSizes.spaceBtwSection),

                  // 2. SMART FEATURES & COMMUNICATION
                  const TSectionHeading(
                    title: "Communication & Alerts",
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),

                  TSettingMenuTile(
                    icon: Icons.chat,
                    title: "Chat System",
                    subTitle: "Buyer inquiries & messaging",
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const UserChatScreen(),
                      ),
                    ),
                  ),

                  TSettingMenuTile(
                    icon: Icons.notifications,
                    title: "Notifications",
                    subTitle: "System alerts & activity updates",
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationScreen(),
                      ),
                    ),
                  ),

                  const SizedBox(height: TSizes.spaceBtwSection),

                  // 3. APP SETTINGS & SECURITY
                  const TSectionHeading(
                    title: "App Settings & Security",
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),

                  TSettingMenuTile(
                    icon: Icons.person,
                    title: "Profile",
                    subTitle: "View and edit your profile",
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProfileScreen(),
                      ),
                    ),
                  ),

                  const ThemeModeSettingTile(),

                  const SizedBox(height: TSizes.spaceBtwItems),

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
                        final remotelyRevoked =
                            await AuthenticationRepository.instance.logout();
                        if (!context.mounted) return;
                        if (!remotelyRevoked) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Could not confirm server revocation; this token may remain valid until it expires.',
                              ),
                            ),
                          );
                        }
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
