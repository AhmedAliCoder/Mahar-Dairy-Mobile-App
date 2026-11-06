import 'package:image_picker/image_picker.dart';

import '../models/animal_model.dart';
import '../repositpries/animal_repository.dart';

class AddAnimalService {
  AddAnimalService._();

  static final AddAnimalService instance = AddAnimalService._();

  final ImagePicker _picker = ImagePicker();

  final AnimalRepository _repository = AnimalRepository.instance;

  // =========================================================
  // PICK MAIN IMAGE
  // =========================================================

  Future<XFile?> pickMainImage() async {
    return await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
  }

  // =========================================================
  // PICK EXTRA IMAGES
  // =========================================================

  Future<List<XFile>> pickExtraImages() async {
    return await _picker.pickMultiImage(imageQuality: 85);
  }

  // =========================================================
  // PICK VIDEO
  // =========================================================

  Future<XFile?> pickVideo() async {
    return await _picker.pickVideo(source: ImageSource.gallery);
  }

  // =========================================================
  // SAVE COMPLETE ANIMAL
  // =========================================================

  Future<AnimalCreationResult> saveAnimal({
    required AnimalModel animal,
    XFile? mainImage,
    List<XFile>? extraImages,
    XFile? video,
  }) async {
    try {
      final result = await _repository.saveAnimal(
        animal: animal,
        mainImage: mainImage,
        extraImages: extraImages ?? [],
        video: video,
      );

      if (result.animalId.isEmpty) {
        throw Exception('Animal ID was not returned by server');
      }

      return result;
    } catch (e) {
      final message = e.toString().replaceFirst('Exception: ', '');
      throw Exception(
        message.startsWith('Failed to save animal:')
            ? message
            : 'Failed to save animal: $message',
      );
    }
  }

  // =========================================================
  // GET ANIMAL
  // =========================================================

  Future<AnimalModel> getAnimal(String animalId) async {
    return await _repository.getAnimal(animalId);
  }

  // =========================================================
  // GET ALL ANIMALS
  // =========================================================

  Future<List<AnimalModel>> getAllAnimals() async {
    return await _repository.getAllAnimals();
  }

  // =========================================================
  // DELETE ANIMAL
  // =========================================================

  Future<void> deleteAnimal(String animalId) async {
    await _repository.deleteAnimal(animalId);
  }
}
