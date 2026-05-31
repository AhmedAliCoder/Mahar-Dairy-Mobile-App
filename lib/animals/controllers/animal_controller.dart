import 'dart:io';

import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:uuid/uuid.dart';

import '../models/animal_model.dart';

class AnimalController {
  final AnimalRepository repository = AnimalRepository();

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
    required String price,
    required String city,
    required String area,
    required String description,
    required File mainImage,
    required List<File> extraImages,
    required File videoFile,
  }) async {
    final id = const Uuid().v4();

    /// Upload Main Image
    final mainImageUrl = await repository.uploadImage(
      mainImage,
      'animals/main/$id',
    );

    /// Upload Extra Images
    final extraImageUrls = await repository.uploadMultipleImages(
      extraImages,
      'animals/extra',
    );

    /// Upload Video
    final videoUrl = await repository.uploadVideo(
      videoFile,
      'animals/videos/$id',
    );

    /// Create Model
    final animal = AnimalModel(
      id: id,
      animalType: animalType,
      breed: breed,
      gender: gender,
      age: age,
      color: color,
      weight: weight,
      healthStatus: healthStatus,
      milkPerDay: milkPerDay,
      lactationPeriod: lactationPeriod,
      saleType: saleType,
      price: price,
      city: city,
      area: area,
      description: description,
      mainImage: mainImageUrl,
      extraImages: extraImageUrls,
      videoUrl: videoUrl,
      createdAt: DateTime.now(),
    );

    /// Save to Firebase
    await repository.addAnimal(animal);
  }
}
