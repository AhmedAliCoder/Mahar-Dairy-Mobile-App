import 'package:flutter/material.dart';

class AdminAnimalScreen extends StatelessWidget {
  const AdminAnimalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
      ),
      itemCount: 6,
      itemBuilder:
          (_, i) => Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Expanded(
                  child: Image.network(
                    "https://via.placeholder.com/150",
                    fit: BoxFit.cover,
                  ),
                ),
                ListTile(
                  title: Text("Cow $i"),
                  subtitle: const Text("Rs 120,000"),
                ),
              ],
            ),
          ),
    );
  }
}
