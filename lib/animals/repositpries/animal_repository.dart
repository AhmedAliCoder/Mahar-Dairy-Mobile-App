import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/utils/http/api_client.dart';

import '../models/animal_model.dart';
import '../utils/animal_media.dart';

typedef AnimalAuthHeaderProvider = Future<Map<String, String>> Function();
typedef AnimalJsonHeaderProvider = Future<Map<String, String>> Function();

class AnimalCreationResult {
  const AnimalCreationResult({required this.animalId, required this.message});

  final String animalId;
  final String message;
}

class AnimalRepository {
  AnimalRepository({
    http.Client? client,
    String? apiBaseUrl,
    AnimalAuthHeaderProvider? authHeaders,
    AnimalJsonHeaderProvider? jsonHeaders,
  }) : _client = client ?? http.Client(),
       _apiBaseUrl =
           '${(apiBaseUrl ?? ApiClient.baseUrl).replaceFirst(RegExp(r'/$'), '')}/api',
       _authHeaders = authHeaders ?? ApiClient.authHeader,
       _jsonHeaders = jsonHeaders ?? ApiClient.jsonHeaders;

  static final AnimalRepository instance = AnimalRepository();

  final http.Client _client;
  final String _apiBaseUrl;
  final AnimalAuthHeaderProvider _authHeaders;
  final AnimalJsonHeaderProvider _jsonHeaders;

  // =========================================================
  // BASE URL
  // =========================================================

  String get baseUrl => _apiBaseUrl;

  Future<AnimalPricePrediction> predictAnimalPrice({
    required String animalType,
    required String breed,
    required String age,
    required String weight,
    required String location,
    required String requestId,
  }) async {
    try {
      final payload = {
        'animalType': animalType,
        'breed': breed,
        'age': age,
        'weight': weight,
        'location': location,
        'requestId': requestId,
      };
      if (kDebugMode) {
        debugPrint('Animal price request $requestId: ${jsonEncode(payload)}');
      }
      final response = await _client
          .post(
            Uri.parse('$baseUrl/animals/price-prediction'),
            headers: await _jsonHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 20));
      final decoded = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      if (response.statusCode == 200) {
        final prediction = AnimalPricePrediction.fromJson(
          Map<String, dynamic>.from(decoded),
        );
        if (prediction.requestId != requestId) {
          throw Exception(
            'AI prediction response did not match the current request.',
          );
        }
        if (kDebugMode) {
          debugPrint(
            'Animal price response $requestId: '
            'Rs. ${prediction.predictedPrice} (${prediction.modelVersion})',
          );
        }
        return prediction;
      }
      final message =
          decoded is Map<String, dynamic> ? decoded['error']?.toString() : null;
      throw Exception(message ?? 'AI price prediction is unavailable.');
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Animal price request $requestId failed: $error');
      }
      throw Exception(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<AnimalHealthPrediction> predictAnimalHealth({
    required String animalType,
    required String breed,
    required String age,
    required String weight,
    required String location,
    required String requestId,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/animals/health-prediction'),
            headers: await _jsonHeaders(),
            body: jsonEncode({
              'animalType': animalType,
              'breed': breed,
              'age': age,
              'weight': weight,
              'location': location,
              'requestId': requestId,
            }),
          )
          .timeout(const Duration(seconds: 20));
      final decoded = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      final data =
          decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
      if (response.statusCode == 200) {
        final prediction = AnimalHealthPrediction.fromJson(data);
        if (prediction.requestId != requestId) {
          throw Exception(
            'AI health response did not match the current request.',
          );
        }
        return prediction;
      }
      throw Exception(
        data['error']?.toString() ?? 'AI health prediction is unavailable.',
      );
    } catch (error) {
      throw Exception(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  // =========================================================
  // SAVE ANIMAL + UPLOAD MEDIA
  // =========================================================

  Future<AnimalCreationResult> saveAnimal({
    required AnimalModel animal,
    XFile? mainImage,
    List<XFile> extraImages = const [],
    XFile? video,
  }) async {
    try {
      if (mainImage == null) {
        throw Exception('A main image is required');
      }
      if (extraImages.length > 4) {
        throw Exception('At most four extra images are allowed');
      }

      final uri = Uri.parse('$baseUrl/animals');

      final request = http.MultipartRequest('POST', uri);

      // -------------------------------------------------------
      // ANIMAL DATA
      // -------------------------------------------------------

      final headers = await _authHeaders();
      if (headers['Authorization'] == null ||
          headers['Authorization']!.isEmpty) {
        throw Exception('Please sign in to submit an animal listing.');
      }
      request.headers.addAll(headers);

      request.fields['animalType'] = animal.animalType;
      request.fields['breed'] = animal.breed;
      request.fields['gender'] = animal.gender;
      request.fields['age'] = animal.age;
      request.fields['color'] = animal.color;
      request.fields['weight'] = animal.weight;
      request.fields['health'] = animal.health;
      request.fields['milk'] = animal.milk;
      if (animal.calves.isNotEmpty) {
        request.fields['calves'] = jsonEncode(
          animal.calves.map((calf) => calf.toJson()).toList(),
        );
      }
      request.fields['lactation'] = '';

      request.fields['saleType'] = animal.saleType;
      request.fields['startPrice'] = animal.startPrice;
      request.fields['auctionDuration'] = animal.auctionDuration;
      request.fields['fixedPrice'] = animal.fixedPrice;
      request.fields['discountPrice'] = '';

      request.fields['city'] = animal.city;
      request.fields['area'] = animal.area;
      request.fields['description'] = animal.description;
      if (animal.aiPredictedPrice != null &&
          animal.aiPredictedPrice! > 0 &&
          animal.aiModelVersion.isNotEmpty &&
          animal.aiPredictionDate != null) {
        request.fields['aiPredictedPrice'] =
            animal.aiPredictedPrice.toString();
        request.fields['aiModelVersion'] = animal.aiModelVersion;
        request.fields['aiPredictionDate'] =
            animal.aiPredictionDate!.toUtc().toIso8601String();
      }
      if (animal.aiPredictedHealth.isNotEmpty &&
          animal.aiHealthModelVersion.isNotEmpty &&
          animal.aiHealthPredictionDate != null) {
        request.fields['aiPredictedHealth'] = animal.aiPredictedHealth;
        request.fields['aiHealthModelVersion'] = animal.aiHealthModelVersion;
        request.fields['aiHealthPredictionDate'] =
            animal.aiHealthPredictionDate!.toUtc().toIso8601String();
        if (animal.aiHealthConfidence != null) {
          request.fields['aiHealthConfidence'] =
              animal.aiHealthConfidence.toString();
        }
      }

      // -------------------------------------------------------
      // MAIN IMAGE
      // -------------------------------------------------------
      request.files.add(
        await AnimalMedia.createMultipartFile('mainImage', mainImage),
      );

      // -------------------------------------------------------
      // EXTRA IMAGES
      // -------------------------------------------------------
      for (final image in extraImages) {
        request.files.add(
          await AnimalMedia.createMultipartFile('extraImages', image),
        );
      }

      // -------------------------------------------------------
      // VIDEO
      // -------------------------------------------------------
      if (video != null) {
        request.files.add(
          await AnimalMedia.createMultipartFile('video', video),
        );
      }
      // -------------------------------------------------------
      // SEND REQUEST
      // -------------------------------------------------------

      final response = await _client.send(request);

      final responseBody = await response.stream.bytesToString();

      Map<String, dynamic> data = {};

      if (responseBody.isNotEmpty) {
        final decoded = jsonDecode(responseBody);
        if (decoded is Map<String, dynamic>) data = decoded;
      }

      // -------------------------------------------------------
      // SUCCESS
      // -------------------------------------------------------

      if (response.statusCode == 200 || response.statusCode == 201) {
        return AnimalCreationResult(
          animalId:
              data['animalId']?.toString() ??
              data['animal']?['id']?.toString() ??
              data['id']?.toString() ??
              '',
          message:
              data['message']?.toString() ??
              'Animal listing created successfully.',
        );
      }

      throw Exception(
        data['error']?.toString() ??
            data['message']?.toString() ??
            'Failed to save animal',
      );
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
      final response = await _client.get(
        Uri.parse('$baseUrl/animals/$animalId'),
        headers: await _jsonHeaders(),
      );

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 200) {
        final animalData = data['animal'] ?? data;

        return AnimalModel.fromJson(Map<String, dynamic>.from(animalData));
      }

      if (response.statusCode == 404) {
        throw Exception('Animal not found');
      }

      throw Exception(
        data['error'] ?? data['message'] ?? 'Failed to get animal',
      );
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
    return fetchAnimals();
  }

  Future<List<AnimalModel>> fetchAnimals({
    String? status,
    String? saleType,
    String? type,
    String? search,
    int limit = 50,
    int offset = 0,
    bool publicOnly = true,
    bool mine = false,
  }) async {
    try {
      final effectiveStatus = publicOnly && !mine ? 'approved' : status;
      final queryParameters = <String, String>{
        if (effectiveStatus != null && effectiveStatus.isNotEmpty)
          'status': effectiveStatus,
        if (saleType != null && saleType.isNotEmpty) 'saleType': saleType,
        if (type != null && type.isNotEmpty) 'type': type,
        if (mine) 'mine': 'true',
        if (search != null && search.isNotEmpty) 'search': search,
        'limit': limit.toString(),
        'offset': offset.toString(),
      };

      final response = await _client.get(
        Uri.parse('$baseUrl/animals').replace(queryParameters: queryParameters),
        headers: await _jsonHeaders(),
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

      throw Exception(
        data['error'] ?? data['message'] ?? 'Failed to get animals',
      );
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

      final response = await _client.put(
        Uri.parse('$baseUrl/animals/${animal.id}'),
        headers: await _jsonHeaders(),
        body: jsonEncode(animal.toJson()),
      );

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 200) {
        return;
      }

      if (response.statusCode == 404) {
        throw Exception('Animal not found');
      }

      throw Exception(
        data['error'] ?? data['message'] ?? 'Failed to update animal',
      );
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
      final response = await _client.delete(
        Uri.parse('$baseUrl/animals/$animalId'),
        headers: await _jsonHeaders(),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        return;
      }

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 404) {
        throw Exception('Animal not found');
      }

      throw Exception(
        data['error'] ?? data['message'] ?? 'Failed to delete animal',
      );
    } catch (e) {
      throw Exception(
        'Failed to delete animal: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  Future<List<Map<String, dynamic>>> getBids(String animalId) async {
    final response = await _client.get(
      Uri.parse('$baseUrl/animals/$animalId/bids'),
      headers: await _jsonHeaders(),
    );
    final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(data['bids'] ?? []);
    }
    throw Exception(data['error'] ?? data['message'] ?? 'Failed to load bids');
  }

  Future<Map<String, dynamic>> getBidSummary(String animalId) async {
    final response = await _client.get(
      Uri.parse('$baseUrl/animals/$animalId/bids'),
      headers: await _jsonHeaders(),
    );
    final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};
    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }
    throw Exception(data['error'] ?? data['message'] ?? 'Failed to load bids');
  }

  Future<Map<String, dynamic>> getBidSnapshot(String animalId) =>
      getBidSummary(animalId);

  Future<void> placeBid({required String animalId, required num amount}) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/animals/$animalId/bids'),
      headers: await _jsonHeaders(),
      body: jsonEncode({'amount': amount}),
    );
    final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};
    if (response.statusCode == 200 || response.statusCode == 201) return;
    throw Exception(data['error'] ?? data['message'] ?? 'Failed to place bid');
  }

  Future<void> moderateAnimal({
    required String animalId,
    required String action,
    String note = '',
  }) async {
    final headers = await _jsonHeaders();
    if (headers['Authorization'] == null || headers['Authorization']!.isEmpty) {
      throw Exception('Please sign in to moderate animal listings.');
    }
    final response = await _client.post(
      Uri.parse('$baseUrl/animals/$animalId/moderate'),
      headers: headers,
      body: jsonEncode({'action': action, 'note': note}),
    );
    final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};
    if (response.statusCode == 200) return;
    throw Exception(
      data['error'] ?? data['message'] ?? 'Failed to moderate animal',
    );
  }
}
