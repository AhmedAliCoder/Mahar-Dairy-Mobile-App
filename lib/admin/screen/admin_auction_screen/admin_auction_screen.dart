import 'package:flutter/material.dart';

class AdminAuctionScreen extends StatelessWidget {
  const AdminAuctionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder:
          (_, i) => Card(
            child: ListTile(
              leading: const Icon(Icons.pets),
              title: Text("Auction Cow $i"),
              subtitle: const Text("Current Bid: Rs 50,000"),
              trailing: ElevatedButton(
                onPressed: () {},
                child: const Text("End"),
              ),
            ),
          ),
    );
  }
}
