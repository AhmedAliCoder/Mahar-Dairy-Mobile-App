import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/header_container.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/search_container.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/curved_edges/curved_edges.dart';
import 'package:online_cattle_mandi/common/widgets/homeAppBar/home_appbar.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class SellerHomeScreen extends StatelessWidget {
  const SellerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          /// ================= HEADER =================
          TCurvedEdge(
            child: TPrimaryHeaderContainer(
              height: 200,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// AppBar
                  const THomeAppBar(),
                  const SizedBox(height: TSizes.spaceBtwItems),

                  /// Search Bar
                  const TSearchContainer(text: "Search animals...."),
                ],
              ),
            ),
          ),

          /// ================= BODY =================
          Padding(
            padding: const EdgeInsets.all(TSizes.defaultSpace),
            child: Column(
              children: [
                /// QUICK ACTIONS
                const Text(
                  "Quick Actions",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: TSizes.spaceBtwItems),
                GridView.count(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: const [
                    QuickActionCard(
                      icon: Icons.add_circle_outline,
                      title: "Animal",
                      textColor: TColors.white,
                      iconColor: TColors.white,
                    ),
                    QuickActionCard(
                      icon: Icons.pets,
                      title: "Animals",
                      textColor: TColors.white,
                      iconColor: TColors.white,
                    ),
                    QuickActionCard(
                      icon: Icons.gavel,
                      title: "Auctions",
                      textColor: TColors.white,
                      iconColor: TColors.white,
                    ),
                  ],
                ),
                const SizedBox(height: TSizes.spaceBtwItems),

                /// DASHBOARD
                const Text(
                  "Dashboard",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: TSizes.spaceBtwItems),
                Row(
                  children: const [
                    Expanded(
                      child: _StatCard(
                        title: "Animals",
                        value: "12",
                        icon: Icons.pets,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: "Sold",
                        value: "5",
                        icon: Icons.check_circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: TSizes.spaceBtwItems),
                Row(
                  children: const [
                    Expanded(
                      child: _StatCard(
                        title: "Auctions",
                        value: "3",
                        icon: Icons.gavel,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: "Earnings",
                        value: "Rs 450k",
                        icon: Icons.account_balance_wallet,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class QuickActionCard extends StatelessWidget {
  const QuickActionCard({
    required this.icon,
    required this.title,
    this.textColor = TColors.black,
    this.iconColor = TColors.black,
  });
  final IconData icon;
  final String title;
  final Color textColor, iconColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(TSizes.defaultSpace / 2),
      decoration: BoxDecoration(
        color: TColors.primaryColor,
        borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 24, color: iconColor),
          const SizedBox(height: TSizes.spaceBtwIcon / 2),
          Text(title, style: textTheme.labelSmall?.copyWith(color: textColor)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TColors.primaryColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 30),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
