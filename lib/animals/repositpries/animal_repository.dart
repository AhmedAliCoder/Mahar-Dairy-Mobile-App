<<<<<<< HEAD
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/utils/http/api_client.dart';

import '../models/animal_model.dart';

class AnimalRepository {
  AnimalRepository._();

  static final AnimalRepository instance = AnimalRepository._();

  // =========================================================
  // BASE URL
  // =========================================================

  static String get baseUrl => ApiClient.baseUrl;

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

      request.headers.addAll(await ApiClient.authHeader());

      request.fields['ownerId'] = animal.ownerId;
      request.fields['animalType'] = animal.animalType;
      request.fields['breed'] = animal.breed;
      request.fields['gender'] = animal.gender;
      request.fields['age'] = animal.age;
      request.fields['color'] = animal.color;
      request.fields['weight'] = animal.weight;
      request.fields['health'] = animal.health;
      request.fields['milk'] = animal.milk;
      request.fields['lactation'] = '';

      request.fields['saleType'] = animal.saleType;
      request.fields['startPrice'] = animal.startPrice;
      request.fields['bidIncrement'] = animal.bidIncrement;
      request.fields['auctionDuration'] = animal.auctionDuration;
      request.fields['fixedPrice'] = animal.fixedPrice;
      request.fields['discountPrice'] = '';

      request.fields['city'] = animal.city;
      request.fields['area'] = animal.area;
      request.fields['description'] = animal.description;

      // -------------------------------------------------------
      // MAIN IMAGE
      // -------------------------------------------------------
      if (mainImage != null) {
        final mainImageBytes = await mainImage.readAsBytes();
        request.files.add(
          http.MultipartFile.fromBytes(
            'mainImage',
            mainImageBytes,
            filename: 'main_image.jpg', // <-- Yahan tabdeeli ki hai
          ),
        );
      }

      // -------------------------------------------------------
      // EXTRA IMAGES
      // -------------------------------------------------------
      for (int i = 0; i < extraImages.length; i++) {
        final extraImageBytes = await extraImages[i].readAsBytes();
        request.files.add(
          http.MultipartFile.fromBytes(
            'extraImages',
            extraImageBytes,
            filename: 'extra_image_$i.jpg', // <-- Yahan tabdeeli ki hai
          ),
        );
      }

      // -------------------------------------------------------
      // VIDEO
      // -------------------------------------------------------
      if (video != null) {
        final videoBytes = await video.readAsBytes();
        request.files.add(
          http.MultipartFile.fromBytes(
            'video',
            videoBytes,
            filename:
                'animal_video.mp4', // <-- Yahan tabdeeli ki hai (video ke liye .mp4)
          ),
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
        headers: await ApiClient.jsonHeaders(),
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
        headers: await ApiClient.jsonHeaders(),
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
        headers: await ApiClient.jsonHeaders(),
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
        headers: await ApiClient.jsonHeaders(),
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

  Future<List<Map<String, dynamic>>> getBids(String animalId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/animals/$animalId/bids'),
      headers: await ApiClient.jsonHeaders(),
    );
    final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(data['bids'] ?? []);
    }
    throw Exception(data['message'] ?? 'Failed to load bids');
  }

  Future<void> placeBid({required String animalId, required num amount}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/animals/$animalId/bids'),
      headers: await ApiClient.jsonHeaders(),
      body: jsonEncode({'amount': amount}),
    );
    final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};
    if (response.statusCode == 200 || response.statusCode == 201) return;
    throw Exception(data['message'] ?? 'Failed to place bid');
=======
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/utils/constants/api_constants.dart';

class AnimalRepository {
  Future<void> addAnimal({
    required Map<String, String> fields,
    required XFile mainImage,
    required List<XFile> extraImages,
    required XFile video,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${APIConstants.baseUrl}/api/animals'),
    )..fields.addAll(fields);

    request.files.add(await _asMultipartFile('mainImage', mainImage));
    for (final image in extraImages) {
      request.files.add(await _asMultipartFile('extraImages', image));
    }
    request.files.add(await _asMultipartFile('video', video));

    final response = await http.Response.fromStream(await request.send());
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Animal API returned ${response.statusCode}: ${response.body}',
      );
    }
  }

  Future<http.MultipartFile> _asMultipartFile(String field, XFile file) async {
    final mimeType = file.mimeType;
    return http.MultipartFile.fromBytes(
      field,
      await file.readAsBytes(),
      filename: file.name,
      contentType: mimeType == null ? null : http.MediaType.parse(mimeType),
    );
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
  }
}
