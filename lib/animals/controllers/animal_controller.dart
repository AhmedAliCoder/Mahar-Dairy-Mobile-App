import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/animal_model.dart';
import '../repositpries/animal_repository.dart';
import '../services/add_animal_service.dart';

typedef AnimalSaveCallback =
    Future<AnimalCreationResult> Function({
      required AnimalModel animal,
      XFile? mainImage,
      List<XFile>? extraImages,
      XFile? video,
    });

class AddAnimalController {
  AddAnimalController({AnimalSaveCallback? saveAnimal})
    : _saveAnimal = saveAnimal ?? AddAnimalService.instance.saveAnimal;

  final AnimalSaveCallback _saveAnimal;

  // =========================================================
  // FORM KEY
  // =========================================================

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
  String? successMessage;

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
    final formIsValid = formKey.currentState?.validate() ?? false;
    if (!formIsValid) return false;
    return saleType != 'auction' ||
        validateAuctionDuration(auctionDuration.text) == null;
  }

  static String? validateAuctionDuration(String? value) {
    final days = int.tryParse(value?.trim() ?? '');
    if (days == null || days < 1 || days > 90) {
      return 'Enter a duration from 1 to 90 days';
    }
    return null;
  }

  // =========================================================
  // MEDIA VALIDATION
  // =========================================================

  String? validateMedia() {
    if (mainImage == null) {
      return 'Please upload main image';
    }

    return null;
  }

  // =========================================================
  // CREATE ANIMAL MODEL
  // =========================================================

  AnimalModel createAnimalModel({
    List<AnimalCalf> calves = const [],
    AnimalPricePrediction? pricePrediction,
    AnimalHealthPrediction? healthPrediction,
  }) {
    return AnimalModel(
      id: '',
      ownerId: '',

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
      vaccinationStatus: '',
      vaccinationDetails: '',

      milk: milk.text.trim(),
      lactation: '',
      breedingInfo: '',
      calves: calves,

      // -----------------------------------------------------
      // SALE TYPE
      // -----------------------------------------------------
      saleType: saleType,

      // -----------------------------------------------------
      // AUCTION
      // -----------------------------------------------------
      startPrice: startPrice.text.trim(),

      bidIncrement: '',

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
      aiPredictedPrice: pricePrediction?.predictedPrice,
      aiModelVersion: pricePrediction?.modelVersion ?? '',
      aiPredictionDate: pricePrediction?.predictionDate,
      aiPredictedHealth: healthPrediction?.predictedHealth ?? '',
      aiHealthConfidence: healthPrediction?.confidence,
      aiHealthModelVersion: healthPrediction?.modelVersion ?? '',
      aiHealthPredictionDate: healthPrediction?.predictionDate,
    );
  }

  // =========================================================
  // ADD ANIMAL
  // =========================================================

  Future<bool> addAnimal({
    List<AnimalCalf> calves = const [],
    AnimalPricePrediction? pricePrediction,
    AnimalHealthPrediction? healthPrediction,
  }) async {
    try {
      if (isLoading) return false;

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

      final AnimalModel animal = createAnimalModel(
        calves: calves,
        pricePrediction: pricePrediction,
        healthPrediction: healthPrediction,
      );

      // -----------------------------------------------------
      // SAVE TO NODE.JS + POSTGRESQL
      // -----------------------------------------------------

      final result = await _saveAnimal(
        animal: animal,
        mainImage: mainImage,
        extraImages: extraImages,
        video: videoFile,
      );
      successMessage = result.message;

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
    successMessage = null;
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
    auctionDuration.dispose();

    // Fixed
    fixedPrice.dispose();

    // Location
    city.dispose();

    // Description
    description.dispose();
  }
}
