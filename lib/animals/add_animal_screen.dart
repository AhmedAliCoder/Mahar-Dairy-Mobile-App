import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mahar_dairy_farm/backend/src/animals/controllers/animal_controller.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class AddAnimalScreen extends StatefulWidget {
  const AddAnimalScreen({super.key});

  @override
  State<AddAnimalScreen> createState() => _AddAnimalScreenState();
}

class _AddAnimalScreenState extends State<AddAnimalScreen> {
  late AddAnimalController controller;

  @override
  void initState() {
    super.initState();

    controller = AddAnimalController();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  // =========================================================
  // IMAGE
  // =========================================================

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

  // =========================================================
  // TEXT FIELD
  // =========================================================

  Widget buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label required';
          }

          return null;
        },
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.pets),
        ),
      ),
    );
  }

  // =========================================================
  // SECTION TITLE
  // =========================================================

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  // =========================================================
  // MAIN IMAGE
  // =========================================================

  Widget mainImageWidget() {
    return GestureDetector(
      onTap: () async {
        await controller.pickMainImage();

        if (mounted) {
          setState(() {});
        }
      },
      child: Container(
        height: 180,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(15),
        ),
        child:
            controller.mainImage == null
                ? const Icon(Icons.camera_alt, size: 45)
                : ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: buildImage(controller.mainImage!),
                ),
      ),
    );
  }

  // =========================================================
  // EXTRA IMAGES
  // =========================================================

  Widget extraImagesWidget() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ...controller.extraImages.map(
          (image) => Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: buildImage(image, width: 80, height: 80),
              ),

              Positioned(
                right: 0,
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      controller.removeExtraImage(image);
                    });
                  },
                  child: const Icon(Icons.cancel, color: Colors.red),
                ),
              ),
            ],
          ),
        ),

        if (controller.extraImages.length < 4)
          GestureDetector(
            onTap: () async {
              await controller.pickExtraImages();

              if (mounted) {
                setState(() {});
              }
            },
            child: Container(
              width: 80,
              height: 80,
              color: Colors.grey[300],
              child: const Icon(Icons.add),
            ),
          ),
      ],
    );
  }

  // =========================================================
  // VIDEO
  // =========================================================

  Widget videoWidget() {
    return GestureDetector(
      onTap: () async {
        await controller.pickVideo();

        if (mounted) {
          setState(() {});
        }
      },
      child: Container(
        height: 120,
        width: double.infinity,
        color: Colors.grey[200],
        child:
            controller.videoFile == null
                ? const Icon(Icons.video_call, size: 45)
                : const Icon(Icons.check_circle, color: Colors.green, size: 45),
      ),
    );
  }

  // =========================================================
  // SALE TYPE
  // =========================================================

  Widget saleTypeCard({
    required String title,
    required IconData icon,
    required String value,
  }) {
    final selected = controller.saleType == value;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            controller.changeSaleType(value);
          });
        },
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: selected ? TColors.primaryColor : Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(icon, color: selected ? Colors.white : Colors.black),

              const SizedBox(height: 5),

              Text(
                title,
                style: TextStyle(color: selected ? Colors.white : Colors.black),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // GET CURRENT USER ID
  // =========================================================

  Future<String?> getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString('userId');
  }

  // =========================================================
  // SUBMIT
  // =========================================================

  Future<void> submitAnimal() async {
    // -------------------------------------------------------
    // FORM VALIDATION
    // -------------------------------------------------------

    if (!controller.validateForm()) {
      return;
    }

    // -------------------------------------------------------
    // MEDIA VALIDATION
    // -------------------------------------------------------

    final mediaError = controller.validateMedia();

    if (mediaError != null) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mediaError)));

      return;
    }

    // -------------------------------------------------------
    // GET LOGGED-IN USER
    // -------------------------------------------------------

    final userId = await getCurrentUserId();

    if (userId == null || userId.isEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User not logged in. Please login first.'),
        ),
      );

      return;
    }

    // -------------------------------------------------------
    // START LOADING
    // -------------------------------------------------------

    setState(() {
      controller.isLoading = true;
    });

    try {
      // -----------------------------------------------------
      // SAVE ANIMAL
      // -----------------------------------------------------

      final success = await controller.addAnimal(userId: userId);

      // -----------------------------------------------------
      // SUCCESS
      // -----------------------------------------------------

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Animal Added Successfully')),
        );

        controller.clearFields();

        setState(() {});
      }
    } catch (e) {
      // -----------------------------------------------------
      // ERROR
      // -----------------------------------------------------

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      // -----------------------------------------------------
      // STOP LOADING
      // -----------------------------------------------------

      if (mounted) {
        setState(() {
          controller.isLoading = false;
        });
      }
    }
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TAppBar(
        title: 'Add New Animal',
        backgroundColor: TColors.primaryColor,
        showBackArrow: true,
      ),

      body: Form(
        key: controller.formKey,

        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              // =================================================
              // MEDIA
              // =================================================
              sectionTitle('Main Image'),

              mainImageWidget(),

              const SizedBox(height: 20),

              sectionTitle('Extra Images'),

              extraImagesWidget(),

              const SizedBox(height: 20),

              sectionTitle('Video'),

              videoWidget(),

              // =================================================
              // BASIC INFORMATION
              // =================================================
              sectionTitle('Basic Information'),

              buildTextField(
                controller: controller.animalType,
                label: 'Animal Type',
              ),

              buildTextField(controller: controller.breed, label: 'Breed'),

              buildTextField(controller: controller.gender, label: 'Gender'),

              buildTextField(
                controller: controller.age,
                label: 'Age',
                keyboardType: TextInputType.number,
              ),

              buildTextField(controller: controller.color, label: 'Color'),

              // =================================================
              // PHYSICAL INFORMATION
              // =================================================
              sectionTitle('Physical Information'),

              buildTextField(controller: controller.weight, label: 'Weight'),

              buildTextField(controller: controller.health, label: 'Health'),

              // =================================================
              // MILK INFORMATION
              // =================================================
              sectionTitle('Milk Information'),

              buildTextField(controller: controller.milk, label: 'Milk / Day'),

              buildTextField(
                controller: controller.lactation,
                label: 'Lactation',
              ),

              // =================================================
              // SALE TYPE
              // =================================================
              sectionTitle('Sale Type'),

              Row(
                children: [
                  saleTypeCard(
                    title: 'Auction',
                    icon: Icons.gavel,
                    value: 'auction',
                  ),

                  const SizedBox(width: 10),

                  saleTypeCard(
                    title: 'Fixed Price',
                    icon: Icons.sell,
                    value: 'fixed',
                  ),
                ],
              ),

              const SizedBox(height: 15),

              // =================================================
              // AUCTION
              // =================================================
              if (controller.saleType == 'auction') ...[
                buildTextField(
                  controller: controller.startPrice,
                  label: 'Start Price',
                  keyboardType: TextInputType.number,
                ),

                buildTextField(
                  controller: controller.bidIncrement,
                  label: 'Bid Increment',
                  keyboardType: TextInputType.number,
                ),

                buildTextField(
                  controller: controller.auctionDuration,
                  label: 'Auction Duration',
                ),
              ],

              // =================================================
              // FIXED PRICE
              // =================================================
              if (controller.saleType == 'fixed') ...[
                buildTextField(
                  controller: controller.fixedPrice,
                  label: 'Fixed Price',
                  keyboardType: TextInputType.number,
                ),
              ],

              // =================================================
              // LOCATION
              // =================================================
              sectionTitle('Location'),

              buildTextField(controller: controller.city, label: 'City'),

              buildTextField(controller: controller.area, label: 'Area'),

              // =================================================
              // DESCRIPTION
              // =================================================
              sectionTitle('Description'),

              TextFormField(
                controller: controller.description,
                maxLines: 5,

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Description required';
                  }

                  return null;
                },

                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                ),
              ),

              const SizedBox(height: 25),

              // =================================================
              // ADD BUTTON
              // =================================================
              SizedBox(
                width: double.infinity,

                child: ElevatedButton(
                  onPressed: controller.isLoading ? null : submitAnimal,

                  child:
                      controller.isLoading
                          ? const SizedBox(
                            height: 22,
                            width: 22,

                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : const Text('Add Animal'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
