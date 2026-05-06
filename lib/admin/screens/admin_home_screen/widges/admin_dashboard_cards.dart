import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/cards/dashboard_card.dart';

class AdminDashboardCards extends StatelessWidget {
  const AdminDashboardCards({super.key});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        /// Row 1
        Row(
          children: [
            Expanded(
              child: DashboardCard(
                number: "120",
                title: "Total Users",
                color: const Color(0xffF6625E),
                icon: Icons.person,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: DashboardCard(
                number: "250",
                title: "Total Orders",
                color: const Color(0xff1AA6A6),
                icon: Icons.local_shipping,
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
                number: "25",
                title: "Live Auction",
                color: const Color(0xffF39C12),
                icon: Icons.gavel,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: DashboardCard(
                number: "3",
                title: "Dispute",
                color: const Color(0xff4B2C4D),
                icon: Icons.warning,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
