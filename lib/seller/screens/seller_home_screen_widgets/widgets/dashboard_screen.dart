import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/cards/dashboard_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        /// Row 1
        Row(
          children: [
            Expanded(
              child: DashboardCard(
                number: "120", // Total Orders
                title: "Total Orders",
                color: const Color(0xffF6625E),
                icon: Icons.shopping_cart,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: DashboardCard(
                number: "RS:45,000", // Total Sales / Revenue
                title: "Total Sales",
                color: const Color(0xff1AA6A6),
                icon: Icons.attach_money,
              ),
            ),
          ],
        ),

        const SizedBox(height: 15),

        /// Row 2
        Row(
          children: [
            Expanded(
              child: DashboardCard(
                number: "25", // Total Products
                title: "Products",
                color: const Color(0xffF39C12),
                icon: Icons.inventory,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: DashboardCard(
                number: "3", // Notifications / Alerts
                title: "Notifications",
                color: const Color(0xff4B2C4D),
                icon: Icons.notifications,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
