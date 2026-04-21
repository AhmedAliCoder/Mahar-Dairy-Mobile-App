import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/seller/screens/product_details/widgets/bid_card.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

class BidListBox extends StatelessWidget {
  const BidListBox({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TColors.primaryColor),
      ),

      child: ListView.builder(
        padding: EdgeInsets.zero,
        itemCount: 10,
        itemBuilder: (context, index) {
          return BidItem(
            name: "Buyer Name ${index + 1}",
            amount: "${100000 - ((index + 1) * 5000)}",
          );
        },
      ),
    );
  }
}
