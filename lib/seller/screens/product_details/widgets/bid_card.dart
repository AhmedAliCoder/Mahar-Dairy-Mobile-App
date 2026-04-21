import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

class BidItem extends StatelessWidget {
  final String name;
  final String amount;

  const BidItem({super.key, required this.name, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: TColors.secondaryColor,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: TColors.primaryColor,
          child: Text(name[0]),
        ),
        title: Text(name),
        trailing: Text(
          "Rs $amount",
          style: const TextStyle(
            color: Colors.green,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
