import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/animals/controllers/animal_controller.dart';
<<<<<<< HEAD
import 'package:shared_preferences/shared_preferences.dart';
=======
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class AddAnimalScreen extends StatefulWidget {
  const AddAnimalScreen({super.key});

  @override
  State<AddAnimalScreen> createState() => _AddAnimalScreenState();
}

class _AddAnimalScreenState extends State<AddAnimalScreen> {
  late AddAnimalController controller;

<<<<<<< HEAD
  String selectedGender = '';
  bool? hasCalves;
  int numberOfCalves = 0;
=======
  final ImagePicker _picker = ImagePicker();
  final AnimalController _animalController = AnimalController();
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48

  final List<Map<String, TextEditingController>> calfControllers = [];
  final List<String> calfGenders = [];

  DateTime? auctionStartDate;
  TimeOfDay? auctionStartTime;

  DateTime? auctionEndDate;
  TimeOfDay? auctionEndTime;

  @override
  void initState() {
    super.initState();

    controller = AddAnimalController();
  }

  @override
  void dispose() {
    controller.dispose();

    for (final calf in calfControllers) {
      for (final fieldController in calf.values) {
        fieldController.dispose();
      }
    }

    super.dispose();
  }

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

<<<<<<< HEAD
  Widget buildTextField({
=======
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
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator:
            requiredField
                ? (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '$label required';
                  }

                  return null;
                }
                : null,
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
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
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
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(15),
        ),
        child:
            controller.videoFile == null
                ? const Icon(Icons.video_call, size: 45)
                : const Icon(Icons.check_circle, color: Colors.green, size: 45),
      ),
    );
  }

  // =========================================================
  // SALE TYPE CARD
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

            // Reset auction data if fixed price selected
            if (value == 'fixed') {
              auctionStartDate = null;
              auctionStartTime = null;
              auctionEndDate = null;
              auctionEndTime = null;

              controller.auctionDuration.clear();
            }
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
  // ANIMAL GENDER
  // =========================================================

  Widget genderSelection() {
    return Card(
      child: Column(
        children: [
          RadioListTile<String>(
            title: const Text('Male'),
            value: 'Male',
            groupValue: selectedGender,
            secondary: const Icon(Icons.male),
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                selectedGender = value;

                controller.gender.text = value;

                // Male does not have calves
                hasCalves = null;

                numberOfCalves = 0;

                clearCalfFields();
              });
            },
          ),

          RadioListTile<String>(
            title: const Text('Female'),
            value: 'Female',
            groupValue: selectedGender,
            secondary: const Icon(Icons.female),
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                selectedGender = value;

                controller.gender.text = value;
              });
            },
          ),
        ],
      ),
    );
  }

  // =========================================================
  // CREATE CALF FIELDS
  // =========================================================

  void createCalfFields(int count) {
    clearCalfFields();

    for (int i = 0; i < count; i++) {
      calfControllers.add({
        'color': TextEditingController(),
        'age': TextEditingController(),
        'weight': TextEditingController(),
        'health': TextEditingController(),
      });

      calfGenders.add('');
    }
  }

  // =========================================================
  // CLEAR CALF FIELDS
  // =========================================================

  void clearCalfFields() {
    for (final calf in calfControllers) {
      for (final fieldController in calf.values) {
        fieldController.dispose();
      }
    }

    calfControllers.clear();

    calfGenders.clear();
  }

  // =========================================================
  // CALVES SECTION
  // =========================================================

  Widget calvesSelection() {
    if (selectedGender != 'Female') {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Calves Information'),

        Card(
          child: Column(
            children: [
              RadioListTile<bool>(
                title: const Text('Yes, this animal has calves'),
                value: true,
                groupValue: hasCalves,
                secondary: const Icon(Icons.check_circle_outline),
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    hasCalves = value;
                  });
                },
              ),

              RadioListTile<bool>(
                title: const Text('No calves'),
                value: false,
                groupValue: hasCalves,
                secondary: const Icon(Icons.cancel_outlined),
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    hasCalves = value;

                    numberOfCalves = 0;

                    clearCalfFields();
                  });
                },
              ),
            ],
          ),
        ),

        // =====================================================
        // NUMBER OF CALVES
        // =====================================================
        if (hasCalves == true) ...[
          const SizedBox(height: 10),

          DropdownButtonFormField<int>(
            value: numberOfCalves == 0 ? null : numberOfCalves,

            decoration: const InputDecoration(
              labelText: 'Number of Calves',
              prefixIcon: Icon(Icons.pets),
            ),

            items: List.generate(5, (index) {
              final count = index + 1;

              return DropdownMenuItem<int>(
                value: count,
                child: Text(
                  '$count '
                  '${count == 1 ? 'Calf' : 'Calves'}',
                ),
              );
            }),

            onChanged: (value) {
              if (value == null) return;

              setState(() {
                numberOfCalves = value;

                createCalfFields(value);
              });
            },
          ),

          // ===================================================
          // CALF DETAILS
          // ===================================================
          if (numberOfCalves > 0) ...[
            const SizedBox(height: 15),

            ...List.generate(numberOfCalves, (index) {
              return buildCalfCard(index);
            }),
          ],
        ],
      ],
    );
  }

  // =========================================================
  // CALF CARD
  // =========================================================

  Widget buildCalfCard(int index) {
    final calf = calfControllers[index];

    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // =================================================
            // TITLE
            // =================================================
            Row(
              children: [
                CircleAvatar(child: Text('${index + 1}')),

                const SizedBox(width: 10),

                Text(
                  'Calf ${index + 1}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            // =================================================
            // GENDER
            // =================================================
            const Text('Gender', style: TextStyle(fontWeight: FontWeight.w600)),

            Row(
              children: [
                Expanded(
                  child: RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Male'),
                    value: 'Male',
                    groupValue: calfGenders[index],
                    onChanged: (value) {
                      if (value == null) return;

                      setState(() {
                        calfGenders[index] = value;
                      });
                    },
                  ),
                ),

                Expanded(
                  child: RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Female'),
                    value: 'Female',
                    groupValue: calfGenders[index],
                    onChanged: (value) {
                      if (value == null) return;

                      setState(() {
                        calfGenders[index] = value;
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // =================================================
            // COLOR
            // =================================================
            buildTextField(controller: calf['color']!, label: 'Color'),

            // =================================================
            // AGE
            // =================================================
            buildTextField(
              controller: calf['age']!,
              label: 'Age',
              keyboardType: TextInputType.number,
            ),

            // =================================================
            // WEIGHT
            // =================================================
            buildTextField(
              controller: calf['weight']!,
              label: 'Weight',
              keyboardType: TextInputType.number,
            ),

            // =================================================
            // HEALTH
            // =================================================
            buildTextField(controller: calf['health']!, label: 'Health'),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // AUCTION START DATE
  // =========================================================

  Future<void> selectAuctionStartDate() async {
    final now = DateTime.now();

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: auctionStartDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (pickedDate != null) {
      setState(() {
        auctionStartDate = pickedDate;

        // Reset end date if it is before new start date
        if (auctionEndDate != null && auctionEndDate!.isBefore(pickedDate)) {
          auctionEndDate = null;
          auctionEndTime = null;
        }

        updateAuctionDuration();
      });
    }
  }

  // =========================================================
  // AUCTION START TIME
  // =========================================================

  Future<void> selectAuctionStartTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: auctionStartTime ?? TimeOfDay.now(),
    );

    if (pickedTime != null) {
      setState(() {
        auctionStartTime = pickedTime;

        updateAuctionDuration();
      });
    }
  }

  // =========================================================
  // AUCTION END DATE
  // =========================================================

  Future<void> selectAuctionEndDate() async {
    if (auctionStartDate == null) {
      return;
    }

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: auctionEndDate ?? auctionStartDate!,
      firstDate: auctionStartDate!,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null) {
      setState(() {
        auctionEndDate = pickedDate;

        updateAuctionDuration();
      });
    }
  }

  // =========================================================
  // AUCTION END TIME
  // =========================================================

  Future<void> selectAuctionEndTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: auctionEndTime ?? TimeOfDay.now(),
    );

    if (pickedTime != null) {
      setState(() {
        auctionEndTime = pickedTime;

        updateAuctionDuration();
      });
    }
  }

  // =========================================================
  // GET START DATETIME
  // =========================================================

  DateTime? getAuctionStartDateTime() {
    if (auctionStartDate == null || auctionStartTime == null) {
      return null;
    }

    return DateTime(
      auctionStartDate!.year,
      auctionStartDate!.month,
      auctionStartDate!.day,
      auctionStartTime!.hour,
      auctionStartTime!.minute,
    );
  }

  // =========================================================
  // GET END DATETIME
  // =========================================================

  DateTime? getAuctionEndDateTime() {
    if (auctionEndDate == null || auctionEndTime == null) {
      return null;
    }

    return DateTime(
      auctionEndDate!.year,
      auctionEndDate!.month,
      auctionEndDate!.day,
      auctionEndTime!.hour,
      auctionEndTime!.minute,
    );
  }

  // =========================================================
  // CALCULATE AUCTION DURATION
  // =========================================================

  String getAuctionDuration() {
    final start = getAuctionStartDateTime();
    final end = getAuctionEndDateTime();

    if (start == null || end == null) {
      return 'Select start and end date/time';
    }

    if (!end.isAfter(start)) {
      return 'End time must be after start time';
    }

    final difference = end.difference(start);

    final days = difference.inDays;

    final hours = difference.inHours % 24;

    final minutes = difference.inMinutes % 60;

    return '$days Days, '
        '$hours Hours, '
        '$minutes Minutes';
  }

  // =========================================================
  // UPDATE CONTROLLER DURATION
  // =========================================================

  void updateAuctionDuration() {
    final duration = getAuctionDuration();

    if (duration != 'Select start and end date/time' &&
        !duration.startsWith('End time')) {
      controller.auctionDuration.text = duration;
    }
  }

  // =========================================================
  // DATE FORMAT
  // =========================================================

  String formatDate(DateTime? date) {
    if (date == null) {
      return 'Select Date';
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  // =========================================================
  // AUCTION SCHEDULE
  // =========================================================

  Widget auctionScheduleWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Auction Schedule'),

        // =====================================================
        // START DATE
        // =====================================================
        Card(
          child: ListTile(
            leading: const Icon(Icons.calendar_month),
            title: const Text('Auction Start Date'),
            subtitle: Text(formatDate(auctionStartDate)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 18),
            onTap: selectAuctionStartDate,
          ),
        ),

        // =====================================================
        // START TIME
        // =====================================================
        Card(
          child: ListTile(
            leading: const Icon(Icons.access_time),
            title: const Text('Auction Start Time'),
            subtitle: Text(
              auctionStartTime == null
                  ? 'Select Time'
                  : auctionStartTime!.format(context),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 18),
            onTap: auctionStartDate == null ? null : selectAuctionStartTime,
          ),
        ),

        const SizedBox(height: 8),

        // =====================================================
        // END DATE
        // =====================================================
        Card(
          child: ListTile(
            leading: const Icon(Icons.event),
            title: const Text('Auction End Date'),
            subtitle: Text(formatDate(auctionEndDate)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 18),
            onTap: auctionStartDate == null ? null : selectAuctionEndDate,
          ),
        ),

        // =====================================================
        // END TIME
        // =====================================================
        Card(
          child: ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Auction End Time'),
            subtitle: Text(
              auctionEndTime == null
                  ? 'Select Time'
                  : auctionEndTime!.format(context),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 18),
            onTap: auctionEndDate == null ? null : selectAuctionEndTime,
          ),
        ),

        const SizedBox(height: 12),

        // =====================================================
        // AUTOMATIC DURATION
        // =====================================================
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: [
              const Icon(Icons.timer),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Auction Duration',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 5),

                    Text(getAuctionDuration()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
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
    // GENDER VALIDATION
    // -------------------------------------------------------

    if (selectedGender.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select animal gender')),
      );

      return;
    }

    // -------------------------------------------------------
    // CALVES VALIDATION
    // -------------------------------------------------------

    if (selectedGender == 'Female') {
      if (hasCalves == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select whether the female has calves'),
          ),
        );

        return;
      }

      if (hasCalves == true && numberOfCalves == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select number of calves')),
        );

        return;
      }

      if (hasCalves == true) {
        for (int i = 0; i < numberOfCalves; i++) {
          if (calfGenders[i].isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Please select gender for '
                  'Calf ${i + 1}',
                ),
              ),
            );

            return;
          }
        }
      }
    }

    // -------------------------------------------------------
    // AUCTION VALIDATION
    // -------------------------------------------------------

    if (controller.saleType == 'auction') {
      if (auctionStartDate == null || auctionStartTime == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select auction start date and time'),
          ),
        );

        return;
      }

      if (auctionEndDate == null || auctionEndTime == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select auction end date and time'),
          ),
        );

        return;
      }

      final start = getAuctionStartDateTime();

      final end = getAuctionEndDateTime();

      if (start == null || end == null) {
        return;
      }

      if (!end.isAfter(start)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Auction end date/time must be after start date/time',
            ),
          ),
        );

        return;
      }

      updateAuctionDuration();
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
    // GET USER
    // -------------------------------------------------------

    /*final userId = await getCurrentUserId();

    if (userId == null || userId.isEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User not logged in. Please login first.'),
        ),
      );

      return;
    }
*/
    // -------------------------------------------------------
    // TEST USER ID
    // -------------------------------------------------------
    // Login ki zaroorat nahi hogi.
    // Backend testing ke liye temporary user ID use ho rahi hai.

    const String userId = 'test-user-001';
    // -------------------------------------------------------
    // LOADING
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

        setState(() {
          selectedGender = '';

          hasCalves = null;

          numberOfCalves = 0;

          clearCalfFields();

          auctionStartDate = null;

          auctionStartTime = null;

          auctionEndDate = null;

          auctionEndTime = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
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

              // =================================================
              // GENDER
              // =================================================
              sectionTitle('Gender'),

              genderSelection(),

              const SizedBox(height: 5),

              // =================================================
              // AGE
              // =================================================
              buildTextField(
                controller: controller.age,
                label: 'Age',
                keyboardType: TextInputType.number,
              ),

              // =================================================
              // COLOR
              // =================================================
              buildTextField(controller: controller.color, label: 'Color'),

              // =================================================
              // CALVES
              // =================================================
              calvesSelection(),

              // =================================================
              // PHYSICAL INFORMATION
              // =================================================
              sectionTitle('Physical Information'),

              buildTextField(
                controller: controller.weight,
                label: 'Weight',
                keyboardType: TextInputType.number,
              ),

              // =================================================
              // Health INFORMATION
              // =================================================
              DropdownButtonFormField<String>(
                value:
                    controller.health.text.isEmpty
                        ? null
                        : controller.health.text,
                decoration: const InputDecoration(
                  labelText: 'Health',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Excellent',
                    child: Text('Excellent'),
                  ),
                  DropdownMenuItem(value: 'Good', child: Text('Good')),
                  DropdownMenuItem(value: 'Average', child: Text('Average')),
                  DropdownMenuItem(value: 'Weak', child: Text('Weak')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    controller.health.text = value;
                  }
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select health';
                  }
                  return null;
                },
              ),

              // =================================================
              // MILK INFORMATION
              // =================================================
              sectionTitle('Milk Information'),

              buildTextField(
                controller: controller.milk,
                label: 'Milk / Day',
                keyboardType: TextInputType.number,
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

                auctionScheduleWidget(),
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

              buildTextField(controller: controller.city, label: 'Address'),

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

<<<<<<< HEAD
              // =================================================
              // ADD BUTTON
              // =================================================
=======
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
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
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
