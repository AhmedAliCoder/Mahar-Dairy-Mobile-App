import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class AddAnimalScreen extends StatefulWidget {
  const AddAnimalScreen({super.key});

  @override
  State<AddAnimalScreen> createState() => _AddAnimalScreenState();
}

class _AddAnimalScreenState extends State<AddAnimalScreen> {
  String saleType = "auction";

  final ImagePicker _picker = ImagePicker();

  File? mainImage;
  List<File> extraImages = [];
  File? videoFile;

  /// ================= PICK MAIN IMAGE =================
  Future<void> pickMainImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        mainImage = File(picked.path);
      });
    }
  }

  /// ================= PICK MULTIPLE IMAGES =================
  Future<void> pickExtraImages() async {
    final pickedFiles = await _picker.pickMultiImage();

    if (pickedFiles.isNotEmpty) {
      setState(() {
        extraImages.addAll(pickedFiles.map((e) => File(e.path)));
      });
    }
  }

  /// ================= PICK VIDEO =================
  Future<void> pickVideo() async {
    final picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        videoFile = File(picked.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TAppBar(
        title: "Add New Animal",
        backgroundColor: TColors.primaryColor,
        showBackArrow: true,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// ================= MAIN IMAGE =================
            const Text(
              "Add Main Image",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),
            GestureDetector(
              onTap: pickMainImage,
              child: Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(15),
                  image:
                      mainImage != null
                          ? DecorationImage(
                            image: FileImage(mainImage!),
                            fit: BoxFit.cover,
                          )
                          : null,
                ),
                child:
                    mainImage == null
                        ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.camera_alt,
                                size: 40,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 10),
                              Text("Upload Main Image"),
                            ],
                          ),
                        )
                        : null,
              ),
            ),

            const SizedBox(height: 15),
            const Text(
              "Add More Images",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            /// ================= EXTRA IMAGES =================
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ...extraImages.map(
                  (img) => Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          img,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              extraImages.remove(img);
                            });
                          },
                          child: const Icon(Icons.cancel, color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),

                if (extraImages.length < 4)
                  GestureDetector(
                    onTap: pickExtraImages,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.add),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 20),

            const Text(
              "Add Animal's Video",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            /// ================= VIDEO =================
            GestureDetector(
              onTap: pickVideo,
              child: Container(
                height: 120,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(15),
                ),
                child:
                    videoFile == null
                        ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.video_call,
                                size: 40,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 10),
                              Text("Upload Video"),
                            ],
                          ),
                        )
                        : const Center(
                          child: Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 40,
                          ),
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

            /// ================= PHYSICAL =================
            const Text(
              "Physical Details",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            _buildTextField("Weight (kg)"),
            _buildTextField("Health Status"),

            const SizedBox(height: 20),

            /// ================= MILK =================
            const Text(
              "Milk Information",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            _buildTextField("Milk Per Day"),
            _buildTextField("Lactation Period"),

            const SizedBox(height: 20),

            /// ================= SALE TYPE =================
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
                    onTap: () => setState(() => saleType = "auction"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _saleTypeCard(
                    title: "Direct",
                    icon: Icons.shopping_cart,
                    isSelected: saleType == "direct",
                    onTap: () => setState(() => saleType = "direct"),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            /// ================= CONDITIONAL =================
            if (saleType == "auction") ...[
              const Text(
                "Auction Details",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              _buildTextField("Starting Price"),
              _buildTextField("Minimum Bid Increment"),
              _buildTextField("Auction Duration"),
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

            /// ================= BUTTON =================
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.all(15),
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
