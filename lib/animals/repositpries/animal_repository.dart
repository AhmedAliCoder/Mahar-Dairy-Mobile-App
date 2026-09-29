import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../models/animal_model.dart';

class AnimalRepository {
  AnimalRepository._();

  static final AnimalRepository instance = AnimalRepository._();

  // =========================================================
  // BASE URL
  // =========================================================

  // Android Emulator:
  static const String baseUrl = 'http://10.0.2.2:5000/api';

  // Physical mobile ke liye baad mein:
  // static const String baseUrl = 'http://192.168.1.10:5000/api';

  // =========================================================
  // SAVE ANIMAL + UPLOAD MEDIA
  // =========================================================

  Future<String> saveAnimal({
    required AnimalModel animal,
    XFile? mainImage,
    List<XFile> extraImages = const [],
    XFile? video,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/animals');

      final request = http.MultipartRequest('POST', uri);

      // -------------------------------------------------------
      // ANIMAL DATA
      // -------------------------------------------------------

      request.fields['ownerId'] = animal.ownerId;
      request.fields['animalType'] = animal.animalType;
      request.fields['breed'] = animal.breed;
      request.fields['gender'] = animal.gender;
      request.fields['age'] = animal.age;
      request.fields['color'] = animal.color;
      request.fields['weight'] = animal.weight;
      request.fields['health'] = animal.health;
      request.fields['milk'] = animal.milk;
      request.fields['lactation'] = animal.lactation;

      request.fields['saleType'] = animal.saleType;
      request.fields['startPrice'] = animal.startPrice;
      request.fields['bidIncrement'] = animal.bidIncrement;
      request.fields['auctionDuration'] = animal.auctionDuration;
      request.fields['fixedPrice'] = animal.fixedPrice;
      request.fields['discountPrice'] = animal.discountPrice;

      request.fields['city'] = animal.city;
      request.fields['area'] = animal.area;
      request.fields['description'] = animal.description;

      // -------------------------------------------------------
      // MAIN IMAGE
      // -------------------------------------------------------

      if (mainImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath('mainImage', mainImage.path),
        );
      }

      // -------------------------------------------------------
      // EXTRA IMAGES
      // -------------------------------------------------------

      for (final image in extraImages) {
        request.files.add(
          await http.MultipartFile.fromPath('extraImages', image.path),
        );
      }

      // -------------------------------------------------------
      // VIDEO
      // -------------------------------------------------------

      if (video != null) {
        request.files.add(
          await http.MultipartFile.fromPath('video', video.path),
        );
      }

      // -------------------------------------------------------
      // SEND REQUEST
      // -------------------------------------------------------

      final response = await request.send();

      final responseBody = await response.stream.bytesToString();

      Map<String, dynamic> data = {};

      if (responseBody.isNotEmpty) {
        data = jsonDecode(responseBody);
      }

      // -------------------------------------------------------
      // SUCCESS
      // -------------------------------------------------------

      if (response.statusCode == 200 || response.statusCode == 201) {
        return data['animalId']?.toString() ??
            data['animal']?['id']?.toString() ??
            data['id']?.toString() ??
            '';
      }

      throw Exception(data['message']?.toString() ?? 'Failed to save animal');
    } catch (e) {
      throw Exception(
        'Failed to save animal: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // =========================================================
  // GET SINGLE ANIMAL
  // =========================================================

  Future<AnimalModel> getAnimal(String animalId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/animals/$animalId'),
        headers: {'Content-Type': 'application/json'},
      );

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 200) {
        final animalData = data['animal'] ?? data;

        return AnimalModel.fromJson(Map<String, dynamic>.from(animalData));
      }

      if (response.statusCode == 404) {
        throw Exception('Animal not found');
      }

      throw Exception(data['message'] ?? 'Failed to get animal');
    } catch (e) {
      throw Exception(
        'Failed to get animal: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // =========================================================
  // GET ALL ANIMALS
  // =========================================================

  Future<List<AnimalModel>> getAllAnimals() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/animals'),
        headers: {'Content-Type': 'application/json'},
      );

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 200) {
        final List animals = data['animals'] ?? [];

        return animals
            .map(
              (animal) =>
                  AnimalModel.fromJson(Map<String, dynamic>.from(animal)),
            )
            .toList();
      }

      throw Exception(data['message'] ?? 'Failed to get animals');
    } catch (e) {
      throw Exception(
        'Failed to get animals: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // =========================================================
  // UPDATE ANIMAL
  // =========================================================

  Future<void> updateAnimal(AnimalModel animal) async {
    try {
      if (animal.id.isEmpty) {
        throw Exception('Animal ID cannot be empty');
      }

      final response = await http.put(
        Uri.parse('$baseUrl/animals/${animal.id}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(animal.toJson()),
      );

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 200) {
        return;
      }

      if (response.statusCode == 404) {
        throw Exception('Animal not found');
      }

      throw Exception(data['message'] ?? 'Failed to update animal');
    } catch (e) {
      throw Exception(
        'Failed to update animal: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // =========================================================
  // DELETE ANIMAL
  // =========================================================

  Future<void> deleteAnimal(String animalId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/animals/$animalId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        return;
      }

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 404) {
        throw Exception('Animal not found');
      }

      throw Exception(data['message'] ?? 'Failed to delete animal');
    } catch (e) {
      throw Exception(
        'Failed to delete animal: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }
}
