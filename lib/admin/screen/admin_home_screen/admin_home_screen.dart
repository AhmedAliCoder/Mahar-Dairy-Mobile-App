import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_home_screen/widgets/admin_dashboard.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_home_screen/widgets/admin_management.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_home_screen/widgets/admin_quickaction.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_order_screen/admin_order_screen.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_payment_screen/admin_payment_screen.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/header_container.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/curved_edges/curved_edges.dart';
import 'package:mahar_dairy_farm/common/widgets/homeAppBar/home_appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/search_container.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key, this.onNavigate});

  final ValueChanged<int>? onNavigate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            /// ================= HEADER =================
            TCurvedEdge(
              child: TPrimaryHeaderContainer(
                height: 200,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// AppBar
                    const HomeAppBar(),

                    const SizedBox(height: TSizes.spaceBtwItems),

                    /// Search Bar
                    const TSearchContainer(
                      text: "Search users, animals, orders...",
                      backgroundColor: TColors.white,
                    ),

                    const SizedBox(height: TSizes.spaceBtwItems),
                  ],
                ),
              ),
            ),

            /// ================= BODY =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TSizes.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: TSizes.spaceBtwItems),

                  /// DASHBOARD
                  const TSectionHeading(
                    title: "Dashboard",
                    showActionButton: false,
                  ),

                  const SizedBox(height: TSizes.spaceBtwItems),

                  const AdminDashboard(),
                  const SizedBox(height: TSizes.spaceBtwItems),

                  /// QUICK ACTIONS
                  const TSectionHeading(
                    title: "Quick Actions",
                    showActionButton: false,
                  ),

                  const SizedBox(height: TSizes.spaceBtwItems),

                  AdminQuickAction(
                    onNavigate: (index) => onNavigate?.call(index),
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),

                  /// MANAGEMENT SECTION
                  const TSectionHeading(
                    title: "Management",
                    showActionButton: false,
                  ),

                  const SizedBox(height: TSizes.spaceBtwItems),

                  Column(
                    children: [
                      AdminManagement(
                        icon: Icons.people,
                        title: "Users Management",
                        subtitle: "Manage users & accounts",
                        color: Colors.blue,
                        onTap: () => onNavigate?.call(1),
                      ),

                      const SizedBox(height: 10),

                      AdminManagement(
                        icon: Icons.pets,
                        title: "Animals Management",
                        subtitle: "Approve & monitor listings",
                        color: Colors.green,
                        onTap: () => onNavigate?.call(2),
                      ),

                      const SizedBox(height: 10),

                      AdminManagement(
                        icon: Icons.shopping_cart,
                        title: "Orders Management",
                        subtitle: "Track & fulfill customer orders",
                        color: Colors.orange,
                        onTap:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AdminOrderScreen(),
                              ),
                            ),
                      ),
                      const SizedBox(height: 10),
                      AdminManagement(
                        icon: Icons.payments,
                        title: "Payment Management",
                        subtitle: "Review demo transactions & COD collection",
                        color: TColors.darkGreen,
                        onTap:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AdminPaymentScreen(),
                              ),
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: TSizes.spaceBtwSection),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
