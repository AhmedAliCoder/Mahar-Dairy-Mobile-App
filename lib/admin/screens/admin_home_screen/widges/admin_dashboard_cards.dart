import 'package:flutter/material.dart';

class AdminDashboardCards extends StatelessWidget {
  const AdminDashboardCards({super.key});

  Widget card(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            Text(
              title,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            card("Users", "1200", Icons.people, Colors.blue),
            card("Sellers", "300", Icons.store, Colors.orange),
          ],
        ),
        Row(
          children: [
            card("Orders", "850", Icons.shopping_cart, Colors.red),
            card("Revenue", "5 Lac", Icons.attach_money, Colors.green),
          ],
        ),
      ],
    );
  }
}
