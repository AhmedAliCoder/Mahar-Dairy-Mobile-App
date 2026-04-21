import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/cards/seller_dashboard_card.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class SellerOrderDashboardScreen extends StatelessWidget {
  const SellerOrderDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        /// Row 1
        Row(
          children: [
            Expanded(
              child: SellerDashboardCard(
                icon: Icons.list_alt,
                title: "Total Orders",
                onTap: () {},
              ),
            ),
            const SizedBox(width: TSizes.spaceBtwItems),
            Expanded(
              child: SellerDashboardCard(
                icon: Icons.pending_actions,
                title: "Orders Pending",
                onTap: () {},
              ),
            ),
          ],
        ),

        const SizedBox(height: TSizes.spaceBtwItems),

        /// Row 2
        Row(
          children: [
            Expanded(
              child: SellerDashboardCard(
                icon: Icons.attach_money,
                title: "Total Revenue",
                onTap: () {},
              ),
            ),
            const SizedBox(width: TSizes.spaceBtwItems),
            Expanded(
              child: SellerDashboardCard(
                icon: Icons.assignment_return,
                title: "Orders Returned",
                onTap: () {},
              ),
            ),
          ],
        ),
      ],
    );
  }
}
