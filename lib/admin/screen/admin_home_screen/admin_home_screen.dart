import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/screen/widgets/custom_card.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: const [
              CustomCard(title: "Total Users", value: "120"),
              CustomCard(title: "Total Animals", value: "80"),
              CustomCard(title: "Active Auctions", value: "15"),
              CustomCard(title: "Revenue", value: "Rs 250,000"),
            ],
          ),
          const SizedBox(height: 20),

          // Dummy Recent Activity
          Expanded(
            child: ListView.builder(
              itemCount: 10,
              itemBuilder:
                  (_, i) => ListTile(
                    leading: const Icon(Icons.notifications),
                    title: Text("User placed bid on Cow #$i"),
                    subtitle: const Text("2 min ago"),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
