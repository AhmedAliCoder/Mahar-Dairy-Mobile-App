import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/widgets/cards/dashboard_card.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        /// Row 1
        Row(
          children: [
            Expanded(
              child: DashboardCard(
                number: "20", // Total Orders
                title: "Animals",
                color: const Color(0xffF6625E),
                icon: Icons.pets,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: DashboardCard(
                number: "RS:4,50,000", // Total Sales / Revenue
                title: "Revenue",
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
                number: "5", // Total Products
                title: "Order",
                color: const Color(0xffF39C12),
                icon: Icons.local_shipping,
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
