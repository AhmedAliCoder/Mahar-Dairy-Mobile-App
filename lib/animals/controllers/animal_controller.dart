<<<<<<< HEAD
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/animal_model.dart';
import '../services/add_animal_service.dart';
=======
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48

class AddAnimalController {
  // =========================================================
  // FORM KEY
  // =========================================================

<<<<<<< HEAD
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  // =========================================================
  // SERVICE
  // =========================================================

  final AddAnimalService service = AddAnimalService.instance;

  // =========================================================
  // BASIC INFORMATION
  // =========================================================

  final TextEditingController animalType = TextEditingController();

  final TextEditingController breed = TextEditingController();

  final TextEditingController gender = TextEditingController();

  final TextEditingController age = TextEditingController();

  final TextEditingController color = TextEditingController();

  // =========================================================
  // PHYSICAL INFORMATION
  // =========================================================

  final TextEditingController weight = TextEditingController();

  final TextEditingController health = TextEditingController();

  final TextEditingController milk = TextEditingController();

  // =========================================================
  // AUCTION INFORMATION
  // =========================================================

  final TextEditingController startPrice = TextEditingController();

  final TextEditingController bidIncrement = TextEditingController();

  final TextEditingController auctionDuration = TextEditingController();

  // =========================================================
  // FIXED PRICE
  // =========================================================

  final TextEditingController fixedPrice = TextEditingController();

  // =========================================================
  // LOCATION
  // =========================================================

  final TextEditingController city = TextEditingController();

  // =========================================================
  // DESCRIPTION
  // =========================================================

  final TextEditingController description = TextEditingController();

  // =========================================================
  // SALE TYPE
  // =========================================================

  String saleType = 'auction';

  // =========================================================
  // LOADING
  // =========================================================

  bool isLoading = false;

  // =========================================================
  // MEDIA
  // =========================================================

  XFile? mainImage;

  XFile? videoFile;

  final List<XFile> extraImages = [];

  // =========================================================
  // CHANGE SALE TYPE
  // =========================================================

  void changeSaleType(String value) {
    saleType = value;

    // If Fixed Price selected,
    // clear auction-related fields.
    if (value == 'fixed') {
      startPrice.clear();
      bidIncrement.clear();
      auctionDuration.clear();
    }

    // If Auction selected,
    // clear fixed price.
    if (value == 'auction') {
      fixedPrice.clear();
    }
  }

  // =========================================================
  // MAIN IMAGE
  // =========================================================

  Future<void> pickMainImage() async {
    try {
      final image = await service.pickMainImage();

      if (image != null) {
        mainImage = image;
      }
    } catch (e) {
      throw Exception('Failed to select main image: $e');
    }
  }

  // =========================================================
  // EXTRA IMAGES
  // =========================================================

  Future<void> pickExtraImages() async {
    try {
      final images = await service.pickExtraImages();

      if (images.isEmpty) {
        return;
      }

      final remaining = 4 - extraImages.length;

      if (remaining <= 0) {
        return;
      }

      extraImages.addAll(images.take(remaining));
    } catch (e) {
      throw Exception('Failed to select extra images: $e');
    }
  }

  // =========================================================
  // REMOVE EXTRA IMAGE
  // =========================================================

  void removeExtraImage(XFile image) {
    extraImages.remove(image);
  }

  // =========================================================
  // VIDEO
  // =========================================================

  Future<void> pickVideo() async {
    try {
      final video = await service.pickVideo();

      if (video != null) {
        videoFile = video;
      }
    } catch (e) {
      throw Exception('Failed to select video: $e');
    }
  }

  // =========================================================
  // FORM VALIDATION
  // =========================================================

  bool validateForm() {
    return formKey.currentState?.validate() ?? false;
  }

  // =========================================================
  // MEDIA VALIDATION
  // =========================================================

  String? validateMedia() {
    if (mainImage == null) {
      return 'Please upload main image';
    }

    if (videoFile == null) {
      return 'Please upload video';
    }

    return null;
  }

  // =========================================================
  // CREATE ANIMAL MODEL
  // =========================================================

  AnimalModel createAnimalModel({required String userId}) {
    return AnimalModel(
      id: '',
      ownerId: userId,

      // -----------------------------------------------------
      // BASIC INFORMATION
      // -----------------------------------------------------
      animalType: animalType.text.trim(),

      breed: breed.text.trim(),

      gender: gender.text.trim(),

      age: age.text.trim(),

      color: color.text.trim(),

      // -----------------------------------------------------
      // PHYSICAL INFORMATION
      // -----------------------------------------------------
      weight: weight.text.trim(),

      health: health.text.trim(),

      milk: milk.text.trim(),

      // -----------------------------------------------------
      // SALE TYPE
      // -----------------------------------------------------
      saleType: saleType,

      // -----------------------------------------------------
      // AUCTION
      // -----------------------------------------------------
      startPrice: startPrice.text.trim(),

      bidIncrement: bidIncrement.text.trim(),

      auctionDuration: auctionDuration.text.trim(),

      // -----------------------------------------------------
      // FIXED PRICE
      // -----------------------------------------------------
      fixedPrice: fixedPrice.text.trim(),

      // -----------------------------------------------------
      // LOCATION
      // -----------------------------------------------------
      city: city.text.trim(),

      // -----------------------------------------------------
      // DESCRIPTION
      // -----------------------------------------------------
      description: description.text.trim(),

      // -----------------------------------------------------
      // MEDIA
      // -----------------------------------------------------
      mainImage: '',

      extraImages: const [],

      videoUrl: '',
      auctionStartDateTime: null,
      auctionEndDateTime: null,
      area: '',
    );
  }

  // =========================================================
  // ADD ANIMAL
  // =========================================================

  Future<bool> addAnimal({required String userId}) async {
    try {
      // -----------------------------------------------------
      // FORM VALIDATION
      // -----------------------------------------------------

      if (!validateForm()) {
        return false;
      }

      // -----------------------------------------------------
      // MEDIA VALIDATION
      // -----------------------------------------------------

      final mediaError = validateMedia();

      if (mediaError != null) {
        throw Exception(mediaError);
      }

      // -----------------------------------------------------
      // START LOADING
      // -----------------------------------------------------

      isLoading = true;

      // -----------------------------------------------------
      // CREATE ANIMAL
      // -----------------------------------------------------

      final AnimalModel animal = createAnimalModel(userId: userId);

      // -----------------------------------------------------
      // SAVE TO NODE.JS + POSTGRESQL
      // -----------------------------------------------------

      await service.saveAnimal(
        animal: animal,
        mainImage: mainImage,
        extraImages: extraImages,
        video: videoFile,
      );

      return true;
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      isLoading = false;
    }
  }

  // =========================================================
  // CLEAR FIELDS
  // =========================================================

  void clearFields() {
    // Basic
    animalType.clear();
    breed.clear();
    gender.clear();
    age.clear();
    color.clear();

    // Physical
    weight.clear();
    health.clear();
    milk.clear();

    // Auction
    startPrice.clear();
    bidIncrement.clear();
    auctionDuration.clear();

    // Fixed
    fixedPrice.clear();

    // Location
    city.clear();

    // Description
    description.clear();

    // Sale type
    saleType = 'auction';

    // Media
    mainImage = null;
    videoFile = null;
    extraImages.clear();

    // Loading
    isLoading = false;
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  void dispose() {
    // Basic
    animalType.dispose();
    breed.dispose();
    gender.dispose();
    age.dispose();
    color.dispose();

    // Physical
    weight.dispose();
    health.dispose();
    milk.dispose();

    // Auction
    startPrice.dispose();
    bidIncrement.dispose();
    auctionDuration.dispose();

    // Fixed
    fixedPrice.dispose();

    // Location
    city.dispose();

    // Description
    description.dispose();
=======
  Future<void> addAnimal({
    required String animalType,
    required String breed,
    required String gender,
    required String age,
    required String color,
    required String weight,
    required String healthStatus,
    required String milkPerDay,
    required String lactationPeriod,
    required String saleType,
    required String startPrice,
    required String city,
    required String area,
    required String description,
    required XFile mainImage,
    required List<XFile> extraImages,
    required XFile videoFile,
  }) async {
    await repository.addAnimal(
      fields: {
        'animalType': animalType,
        'breed': breed,
        'gender': gender,
        'age': age,
        'color': color,
        'weight': weight,
        'healthStatus': healthStatus,
        'milkPerDay': milkPerDay,
        'lactationPeriod': lactationPeriod,
        'saleType': saleType,
        'startPrice': startPrice,
        'city': city,
        'area': area,
        'description': description,
      },
      mainImage: mainImage,
      extraImages: extraImages,
      video: videoFile,
    );
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
  }
}
