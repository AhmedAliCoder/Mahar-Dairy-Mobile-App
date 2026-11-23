import 'dart:async';
import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/animals/controllers/animal_controller.dart';
import 'package:mahar_dairy_farm/animals/add_animal_confirmation_screen.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/roles.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddAnimalScreen extends StatefulWidget {
  const AddAnimalScreen({super.key, this.animalRepository});

  final AnimalRepository? animalRepository;

  @override
  State<AddAnimalScreen> createState() => _AddAnimalScreenState();
}

class _AddAnimalScreenState extends State<AddAnimalScreen> {
  late AddAnimalController controller;
  late final AnimalRepository _animalRepository;

  String selectedGender = '';
  bool? hasCalves;
  int numberOfCalves = 0;

  final List<Map<String, TextEditingController>> calfControllers = [];
  final List<String> calfGenders = [];
  final NumberFormat _priceFormat = NumberFormat('#,##0.##', 'en_US');
  Timer? _predictionDebounce;
  Timer? _healthPredictionDebounce;
  int _predictionRequestId = 0;
  int _healthPredictionRequestId = 0;
  bool _isPricePredictionLoading = false;
  AnimalPricePrediction? _pricePrediction;
  String? _pricePredictionError;
  bool _isHealthPredictionLoading = false;
  AnimalHealthPrediction? _healthPrediction;
  String? _healthPredictionError;

  @override
  void initState() {
    super.initState();

    _animalRepository = widget.animalRepository ?? AnimalRepository.instance;
    controller = AddAnimalController();
    controller.animalType.addListener(_schedulePricePrediction);
    controller.breed.addListener(_schedulePricePrediction);
    controller.age.addListener(_schedulePricePrediction);
    controller.weight.addListener(_schedulePricePrediction);
    controller.city.addListener(_schedulePricePrediction);
    controller.animalType.addListener(_scheduleHealthPrediction);
    controller.breed.addListener(_scheduleHealthPrediction);
    controller.age.addListener(_scheduleHealthPrediction);
    controller.weight.addListener(_scheduleHealthPrediction);
    controller.city.addListener(_scheduleHealthPrediction);
  }

  @override
  void dispose() {
    _predictionDebounce?.cancel();
    _healthPredictionDebounce?.cancel();
    controller.animalType.removeListener(_schedulePricePrediction);
    controller.breed.removeListener(_schedulePricePrediction);
    controller.age.removeListener(_schedulePricePrediction);
    controller.weight.removeListener(_schedulePricePrediction);
    controller.city.removeListener(_schedulePricePrediction);
    controller.animalType.removeListener(_scheduleHealthPrediction);
    controller.breed.removeListener(_scheduleHealthPrediction);
    controller.age.removeListener(_scheduleHealthPrediction);
    controller.weight.removeListener(_scheduleHealthPrediction);
    controller.city.removeListener(_scheduleHealthPrediction);
    controller.dispose();

    for (final calf in calfControllers) {
      for (final fieldController in calf.values) {
        fieldController.dispose();
      }
    }

    super.dispose();
  }

  void _schedulePricePrediction() {
    _predictionDebounce?.cancel();
    final requestId = ++_predictionRequestId;
    final correlationId =
        'add-animal-${DateTime.now().microsecondsSinceEpoch}-$requestId';
    final animalType = controller.animalType.text.trim();
    final breed = controller.breed.text.trim();
    final age = controller.age.text.trim();
    final weight = controller.weight.text.trim();
    final location = controller.city.text.trim();
    final isReady = [
      animalType,
      breed,
      age,
      weight,
      location,
    ].every((value) => value.isNotEmpty);

    setState(() {
      _pricePrediction = null;
      _pricePredictionError = null;
      _isPricePredictionLoading = isReady;
    });
    if (!isReady) return;

    _predictionDebounce = Timer(const Duration(milliseconds: 650), () async {
      try {
        final prediction = await _animalRepository.predictAnimalPrice(
          animalType: animalType,
          breed: breed,
          age: age,
          weight: weight,
          location: location,
          requestId: correlationId,
        );
        if (!mounted ||
            requestId != _predictionRequestId ||
            prediction.requestId != correlationId) {
          return;
        }
        setState(() {
          _pricePrediction = prediction;
          _isPricePredictionLoading = false;
        });
      } catch (error) {
        if (!mounted || requestId != _predictionRequestId) return;
        setState(() {
          _pricePredictionError = error.toString().replaceFirst(
            'Exception: ',
            '',
          );
          _isPricePredictionLoading = false;
        });
      }
    });
  }

  void _scheduleHealthPrediction() {
    _healthPredictionDebounce?.cancel();
    final requestId = ++_healthPredictionRequestId;
    final correlationId =
        'add-animal-health-${DateTime.now().microsecondsSinceEpoch}-$requestId';
    final animalType = controller.animalType.text.trim();
    final breed = controller.breed.text.trim();
    final age = controller.age.text.trim();
    final weight = controller.weight.text.trim();
    final location = controller.city.text.trim();
    final isReady = [
      animalType,
      breed,
      age,
      weight,
      location,
    ].every((value) => value.isNotEmpty);

    setState(() {
      _healthPrediction = null;
      _healthPredictionError = null;
      _isHealthPredictionLoading = isReady;
    });
    if (!isReady) return;

    _healthPredictionDebounce = Timer(
      const Duration(milliseconds: 650),
      () async {
        try {
          final prediction = await _animalRepository.predictAnimalHealth(
            animalType: animalType,
            breed: breed,
            age: age,
            weight: weight,
            location: location,
            requestId: correlationId,
          );
          if (!mounted ||
              requestId != _healthPredictionRequestId ||
              prediction.requestId != correlationId) {
            return;
          }
          setState(() {
            _healthPrediction = prediction;
            _isHealthPredictionLoading = false;
          });
        } catch (error) {
          if (!mounted || requestId != _healthPredictionRequestId) return;
          setState(() {
            _healthPredictionError = error.toString().replaceFirst(
              'Exception: ',
              '',
            );
            _isHealthPredictionLoading = false;
          });
        }
      },
    );
  }

  Widget _pricePredictionCard() {
    final prediction = _pricePrediction;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        border: Border.all(color: const Color(0xFF198754)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AI Price Prediction',
            style: TextStyle(
              color: Color(0xFF14532D),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          if (_isPricePredictionLoading)
            const Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Text('Estimating market value...'),
              ],
            )
          else if (prediction != null)
            Text(
              'Rs. ${_priceFormat.format(prediction.predictedPrice)}',
              style: const TextStyle(
                color: Color(0xFF14532D),
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            )
          else if (_pricePredictionError != null) ...[
            Text(
              'Prediction unavailable: $_pricePredictionError. You can still add this animal.',
              style: const TextStyle(color: Colors.black87),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _schedulePricePrediction,
              child: const Text('Retry prediction'),
            ),
          ] else
            const Text(
              'Enter animal type, breed, age, weight, and a supported city to get an estimate.',
            ),
          const SizedBox(height: 4),
          const Text(
            'Estimated price generated from the trained model; your seller price stays separate.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _healthPredictionCard() {
    final prediction = _healthPrediction;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        border: Border.all(color: const Color(0xFF198754)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AI Health Prediction',
            style: TextStyle(
              color: Color(0xFF14532D),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          if (_isHealthPredictionLoading)
            const Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Text('Assessing health characteristics...'),
              ],
            )
          else if (prediction != null) ...[
            Text(
              'Predicted health: ${prediction.predictedHealth}',
              style: const TextStyle(
                color: Color(0xFF14532D),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (prediction.confidence != null)
              Text(
                'Model probability: '
                '${(prediction.confidence! * 100).toStringAsFixed(0)}%',
              ),
          ] else if (_healthPredictionError != null)
            Text(
              'Prediction unavailable: $_healthPredictionError. '
              'You can still add this animal.',
              style: const TextStyle(color: Colors.black87),
            )
          else
            const Text(
              'Enter animal type, breed, age, weight, and a supported city to get an estimate.',
            ),
          const SizedBox(height: 4),
          const Text(
            'This AI-generated estimate is informational and does not replace a veterinary examination.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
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

  Widget buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = true,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator:
            validator ??
            (requiredField
                ? (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '$label required';
                  }
                  return null;
                }
                : null),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(fieldIcon(label)),
        ),
      ),
    );
  }

  IconData fieldIcon(String label) {
    final normalized = label.toLowerCase();
    if (normalized.contains('breed')) return Icons.category;
    if (normalized.contains('age')) return Icons.calendar_month;
    if (normalized.contains('weight')) return Icons.scale;
    if (normalized.contains('health')) return Icons.medical_services;
    if (normalized.contains('milk')) return Icons.local_drink;
    if (normalized.contains('price')) return Icons.currency_exchange;
    if (normalized.contains('duration')) return Icons.timer;
    if (normalized.contains('address') || normalized.contains('location')) {
      return Icons.location_on;
    }
    return Icons.pets;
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
      color: const Color(0xFFE8F5E9),
      child: Column(
        children: [
          RadioListTile<String>(
            title: const Text('Male'),
            value: 'Male',
            activeColor: TColors.primaryColor,
            groupValue: selectedGender,
            secondary: const Icon(Icons.male),
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                selectedGender = value;

                controller.gender.text = value;
                controller.milk.clear();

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
            activeColor: TColors.primaryColor,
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
  // MILK INFORMATION
  // =========================================================

  Widget milkInformation() {
    if (selectedGender != 'Female') {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Milk Information'),
        buildTextField(
          controller: controller.milk,
          label: 'Milk / Day',
          keyboardType: TextInputType.number,
        ),
      ],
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
          color: const Color(0xFFE8F5E9),
          child: Column(
            children: [
              RadioListTile<bool>(
                activeColor: TColors.primaryColor,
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
  // SUBMIT
  // =========================================================

  Future<void> submitAnimal() async {
    if (controller.isLoading) return;

    // -------------------------------------------------------
    // FORM VALIDATION
    // -------------------------------------------------------

    if (!controller.validateForm()) {
      return;
    }

    if (_isPricePredictionLoading) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Wait for the AI price estimate to finish before saving.',
          ),
        ),
      );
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

    try {
      final calves = [
        for (var i = 0; i < calfControllers.length; i++)
          AnimalCalf(
            gender: calfGenders[i],
            color: calfControllers[i]['color']!.text.trim(),
            age: calfControllers[i]['age']!.text.trim(),
            weight: calfControllers[i]['weight']!.text.trim(),
            health: calfControllers[i]['health']!.text.trim(),
          ),
      ];
      final animal = controller.createAnimalModel(
        calves: calves,
        pricePrediction: _pricePrediction,
        healthPrediction: _healthPrediction,
      );
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder:
              (_) => AnimalListingConfirmationScreen(
                animal: animal,
                mainImage: controller.mainImage!,
                extraImages: List<XFile>.unmodifiable(controller.extraImages),
                video: controller.videoFile,
                onConfirm: () async {
                  final saved = await controller.addAnimal(
                    calves: calves,
                    pricePrediction: _pricePrediction,
                    healthPrediction: _healthPrediction,
                  );
                  if (!saved) {
                    throw Exception('The animal listing was not saved.');
                  }
                },
              ),
        ),
      );
      if (confirmed != true || !mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            controller.successMessage ?? 'Animal listing created successfully.',
          ),
        ),
      );
      controller.clearFields();
      setState(() {
        selectedGender = '';
        hasCalves = null;
        numberOfCalves = 0;
        clearCalfFields();
      });

      final preferences = await SharedPreferences.getInstance();
      final role = AppRoles.normalize(preferences.getString('role'));
      if (!mounted) return;
      await Navigator.of(context).pushAndRemoveUntil<void>(
        MaterialPageRoute<void>(builder: (_) => AppRoles.auctionHomeFor(role)),
        (_) => false,
      );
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

              DropdownButtonFormField<String>(
                value:
                    controller.animalType.text.isEmpty
                        ? null
                        : controller.animalType.text,
                decoration: const InputDecoration(
                  labelText: 'Animal Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'Cow', child: Text('Cow')),
                  DropdownMenuItem(value: 'Buffalo', child: Text('Buffalo')),
                  DropdownMenuItem(value: 'Goat', child: Text('Goat')),
                  DropdownMenuItem(value: 'Sheep', child: Text('Sheep')),
                ],
                onChanged: (value) {
                  controller.animalType.text = value ?? '';
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select animal type';
                  }
                  return null;
                },
              ),
              SizedBox(height: TSizes.sm),

              buildTextField(controller: controller.breed, label: 'Breed'),

              // =================================================
              // GENDER
              // =================================================
              sectionTitle('Gender'),

              genderSelection(),

              const SizedBox(height: 10),

              // =================================================
              // AGE
              // =================================================
              buildTextField(
                controller: controller.age,
                label: 'Age (Years)',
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
                label: 'Weight (Kg)',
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
              milkInformation(),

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
                  controller: controller.auctionDuration,
                  label: 'Auction Duration (days)',
                  keyboardType: TextInputType.number,
                  validator: AddAnimalController.validateAuctionDuration,
                ),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    border: Border.all(color: const Color(0xFF198754)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Note: Automatic Auction Increment',
                        style: TextStyle(
                          color: Color(0xFF14532D),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text('PKR 0–50,000: PKR 2,000 increment.'),
                      Text('PKR 50,001–200,000: PKR 5,000 increment.'),
                      Text('PKR 200,001–500,000: PKR 10,000 increment.'),
                      Text('Above PKR 500,000: PKR 20,000 increment.'),
                      SizedBox(height: 6),
                      Text(
                        'The increment is based on the current highest bid and cannot be changed or overridden.',
                      ),
                    ],
                  ),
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

              buildTextField(
                controller: controller.city,
                label: 'City / Location',
              ),
              _pricePredictionCard(),
              _healthPredictionCard(),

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
                          : const Text('Review Listing'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
