import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class AddAnimalScreen extends StatefulWidget {
  const AddAnimalScreen({super.key});

  @override
  State<AddAnimalScreen> createState() => _AddAnimalScreenState();
}

class _AddAnimalScreenState extends State<AddAnimalScreen> {
  String saleType = "auction"; // default

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TAppBar(
        title: const Text(
          "Add New Animal",
          style: TextStyle(
            fontSize: 22,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: TColors.primaryColor,
        showBackArrow: true,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// ================= IMAGE PICKER =================
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.camera_alt, size: 40, color: Colors.grey),
                    SizedBox(height: 10),
                    Text("Upload Animal Image"),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// ================= BASIC INFO =================
            const Text(
              "Basic Information",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            _buildTextField("Animal Type (Cow, Buffalo, Goat)"),
            _buildTextField("Breed"),
            _buildTextField("Gender"),
            _buildTextField("Age"),
            _buildTextField("Color"),

            const SizedBox(height: 20),

            /// ================= PHYSICAL DETAILS =================
            const Text(
              "Physical Details",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            _buildTextField("Weight (kg)"),
            _buildTextField("Health Status"),

            const SizedBox(height: 20),

            /// ================= MILK INFO =================
            const Text(
              "Milk Information",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            _buildTextField("Milk Per Day (Liters)"),
            _buildTextField("Lactation Period"),

            const SizedBox(height: 20),

            /// ================= SELLING TYPE =================
            const Text(
              "Select Selling Type",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: _saleTypeCard(
                    title: "Auction",
                    icon: Icons.trending_up,
                    isSelected: saleType == "auction",
                    onTap: () {
                      setState(() {
                        saleType = "auction";
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _saleTypeCard(
                    title: "Direct",
                    icon: Icons.shopping_cart,
                    isSelected: saleType == "direct",
                    onTap: () {
                      setState(() {
                        saleType = "direct";
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            /// ================= CONDITIONAL FIELDS =================
            if (saleType == "auction") ...[
              const Text(
                "Auction Details",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              _buildTextField("Starting Price"),
              _buildTextField("Minimum Bid Increment"),
              _buildTextField("Auction Duration (Hours)"),
            ],

            if (saleType == "direct") ...[
              const Text(
                "Direct Sale Details",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              _buildTextField("Fixed Price"),
              _buildTextField("Discount Price (Optional)"),
            ],

            const SizedBox(height: 20),

            /// ================= LOCATION =================
            const Text(
              "Location",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            _buildTextField("City"),
            _buildTextField("Area / Village"),

            const SizedBox(height: 20),

            /// ================= DESCRIPTION =================
            const Text(
              "Description",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            TextField(
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "Write animal details...",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 30),

            /// ================= SUBMIT BUTTON =================
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(15),
                  backgroundColor: Colors.green,
                ),
                child: const Text("Add Animal", style: TextStyle(fontSize: 16)),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  /// ================= TEXT FIELD =================
  Widget _buildTextField(String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        decoration: InputDecoration(
          hintText: hint,
          labelText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  /// ================= SALE TYPE CARD =================
  Widget _saleTypeCard({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isSelected ? TColors.primaryColor : Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.black),
            const SizedBox(height: 5),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
