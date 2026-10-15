import 'dart:io' as io;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/animals/controllers/animal_controller.dart';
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
  final AnimalController _animalController = AnimalController();

  XFile? mainImage;
  List<XFile> extraImages = [];
  XFile? videoFile;

  final _formKey = GlobalKey<FormState>();

  // Controllers
  final animalTypeController = TextEditingController();
  final breedController = TextEditingController();
  final genderController = TextEditingController();
  final ageController = TextEditingController();
  final colorController = TextEditingController();

  final weightController = TextEditingController();
  final healthController = TextEditingController();

  final milkController = TextEditingController();
  final lactationController = TextEditingController();

  final startPriceController = TextEditingController();
  final bidIncrementController = TextEditingController();
  final auctionDurationController = TextEditingController();

  final fixedPriceController = TextEditingController();
  final discountPriceController = TextEditingController();

  final cityController = TextEditingController();
  final areaController = TextEditingController();

  final descriptionController = TextEditingController();

  bool isLoading = false;

  /// ================= IMAGE HELPER =================
  Widget buildImage(XFile file, {double? width, double? height}) {
    return kIsWeb
        ? Image.network(
          file.path,
          width: width,
          height: height,
          fit: BoxFit.cover,
        )
        : Image.file(
          io.File(file.path),
          width: width,
          height: height,
          fit: BoxFit.cover,
        );
  }

  /// ================= PICKERS =================
  Future<void> pickMainImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => mainImage = picked);
  }

  Future<void> pickExtraImages() async {
    final picked = await _picker.pickMultiImage();
    setState(() {
      extraImages.addAll(picked.take(4 - extraImages.length));
    });
  }

  Future<void> pickVideo() async {
    final picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked != null) setState(() => videoFile = picked);
  }

  /// ================= SUBMIT =================
  Future<void> addAnimal() async {
    if (!_formKey.currentState!.validate()) return;

    if (mainImage == null) {
      showMessage("Please upload main image");
      return;
    }

    if (videoFile == null) {
      showMessage("Please upload video");
      return;
    }

    setState(() => isLoading = true);
    try {
      await _animalController.addAnimal(
        animalType: animalTypeController.text.trim(),
        breed: breedController.text.trim(),
        gender: genderController.text.trim(),
        age: ageController.text.trim(),
        color: colorController.text.trim(),
        weight: weightController.text.trim(),
        healthStatus: healthController.text.trim(),
        milkPerDay: milkController.text.trim(),
        lactationPeriod: lactationController.text.trim(),
        saleType: saleType,
        startPrice:
            saleType == "auction"
                ? startPriceController.text.trim()
                : fixedPriceController.text.trim(),
        city: cityController.text.trim(),
        area: areaController.text.trim(),
        description: descriptionController.text.trim(),
        mainImage: mainImage!,
        extraImages: extraImages,
        videoFile: videoFile!,
      );

      if (!mounted) return;
      showMessage("Animal Added Successfully");
      clearFields();
    } catch (error) {
      if (!mounted) return;
      showMessage("Failed to add animal: $error");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void clearFields() {
    animalTypeController.clear();
    breedController.clear();
    genderController.clear();
    ageController.clear();
    colorController.clear();
    weightController.clear();
    healthController.clear();
    milkController.clear();
    lactationController.clear();
    startPriceController.clear();
    bidIncrementController.clear();
    auctionDurationController.clear();
    fixedPriceController.clear();
    discountPriceController.clear();
    cityController.clear();
    areaController.clear();
    descriptionController.clear();

    setState(() {
      mainImage = null;
      extraImages.clear();
      videoFile = null;
      saleType = "auction";
    });
  }

  void showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    animalTypeController.dispose();
    breedController.dispose();
    genderController.dispose();
    ageController.dispose();
    colorController.dispose();
    weightController.dispose();
    healthController.dispose();
    milkController.dispose();
    lactationController.dispose();
    startPriceController.dispose();
    bidIncrementController.dispose();
    auctionDurationController.dispose();
    fixedPriceController.dispose();
    discountPriceController.dispose();
    cityController.dispose();
    areaController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  /// ================= TEXTFIELD =================
  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator:
            (value) => value == null || value.isEmpty ? "$hint required" : null,
        decoration: InputDecoration(
          labelText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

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
              style: TextStyle(color: isSelected ? Colors.white : Colors.black),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TAppBar(
        title: "Add New Animal",
        backgroundColor: TColors.primaryColor,
        showBackArrow: true,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// MAIN IMAGE
              sectionTitle("Main Image"),
              GestureDetector(
                onTap: pickMainImage,
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child:
                      mainImage == null
                          ? const Icon(Icons.camera_alt, size: 40)
                          : ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: buildImage(mainImage!),
                          ),
                ),
              ),

              const SizedBox(height: 20),

              /// EXTRA IMAGES
              sectionTitle("Extra Images"),
              Wrap(
                spacing: 10,
                children: [
                  ...extraImages.map(
                    (img) => Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: buildImage(img, width: 80, height: 80),
                        ),
                        Positioned(
                          right: 0,
                          child: GestureDetector(
                            onTap: () {
                              setState(() => extraImages.remove(img));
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
                        color: Colors.grey[300],
                        child: const Icon(Icons.add),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 20),

              /// VIDEO
              sectionTitle("Video"),
              GestureDetector(
                onTap: pickVideo,
                child: Container(
                  height: 120,
                  width: double.infinity,
                  color: Colors.grey[200],
                  child:
                      videoFile == null
                          ? const Icon(Icons.video_call, size: 40)
                          : const Icon(Icons.check_circle, color: Colors.green),
                ),
              ),

              const SizedBox(height: 20),

              /// BASIC INFO
              sectionTitle("Basic Info"),
              _buildTextField(
                controller: animalTypeController,
                hint: "Animal Type",
              ),
              _buildTextField(controller: breedController, hint: "Breed"),
              _buildTextField(controller: genderController, hint: "Gender"),
              _buildTextField(
                controller: ageController,
                hint: "Age",
                keyboardType: TextInputType.number,
              ),
              _buildTextField(controller: colorController, hint: "Color"),

              /// PHYSICAL
              sectionTitle("Physical"),
              _buildTextField(controller: weightController, hint: "Weight"),
              _buildTextField(controller: healthController, hint: "Health"),

              /// MILK
              sectionTitle("Milk"),
              _buildTextField(controller: milkController, hint: "Milk/day"),
              _buildTextField(
                controller: lactationController,
                hint: "Lactation",
              ),

              /// SALE
              sectionTitle("Sale Type"),
              Row(
                children: [
                  _saleTypeCard(
                    title: "Auction",
                    icon: Icons.gavel,
                    isSelected: saleType == "auction",
                    onTap: () => setState(() => saleType = "auction"),
                  ),
                  const SizedBox(width: 12),
                  _saleTypeCard(
                    title: "Fixed Price",
                    icon: Icons.sell,
                    isSelected: saleType == "fixed",
                    onTap: () => setState(() => saleType = "fixed"),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildTextField(
                controller:
                    saleType == "auction"
                        ? startPriceController
                        : fixedPriceController,
                hint: saleType == "auction" ? "Starting Price" : "Price",
                keyboardType: TextInputType.number,
              ),

              /// LOCATION
              sectionTitle("Location"),
              _buildTextField(controller: cityController, hint: "City"),
              _buildTextField(controller: areaController, hint: "Area"),

              /// DESCRIPTION
              sectionTitle("Description"),
              _buildTextField(
                controller: descriptionController,
                hint: "Description",
              ),

              const SizedBox(height: 20),

              /// BUTTON
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isLoading ? null : addAnimal,
                  child:
                      isLoading
                          ? const CircularProgressIndicator()
                          : const Text("Add Animal"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
