import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/providers/animal_provider.dart';
import 'package:mahar_dairy_farm/common/widgets/cards/dashboard_card.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AnimalProvider>(
      builder: (context, provider, _) {
        final animals = provider.animals;
        final auctions = animals.where((animal) => animal.saleType == 'auction');
        final directSales = animals.where((animal) => animal.saleType == 'fixed');
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: DashboardCard(
                    number: '${animals.length}',
                    title: 'Available animals',
                    color: const Color(0xffF6625E),
                    icon: Icons.pets,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: DashboardCard(
                    number: '${auctions.length}',
                    title: 'Auction listings',
                    color: const Color(0xff1AA6A6),
                    icon: Icons.gavel,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: DashboardCard(
                    number: '${directSales.length}',
                    title: 'Direct sale listings',
                    color: const Color(0xffF39C12),
                    icon: Icons.sell,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: DashboardCard(
                    number: 'N/A',
                    title: 'Orders unavailable',
                    color: const Color(0xff4B2C4D),
                    icon: Icons.local_shipping,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
