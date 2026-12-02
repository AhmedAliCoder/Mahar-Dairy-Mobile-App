import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/utils/http/api_client.dart';
import 'package:mahar_dairy_farm/utils/offline/offline_store.dart';
import 'package:mahar_dairy_farm/utils/network/connection_monitor.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/animal_model.dart';
import '../models/offline_animal_draft.dart';
import '../utils/animal_media.dart';

typedef AnimalAuthHeaderProvider = Future<Map<String, String>> Function();
typedef AnimalJsonHeaderProvider = Future<Map<String, String>> Function();

class AnimalCreationResult {
  const AnimalCreationResult({
    required this.animalId,
    required this.message,
    this.isPendingSync = false,
    this.operationId = '',
  });

  final String animalId;
  final String message;
  final bool isPendingSync;
  final String operationId;
}

class _AnimalResponseException implements Exception {
  const _AnimalResponseException(this.statusCode, this.message);

  final int statusCode;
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
    if (mainImage == null) {
      throw Exception('A main image is required.');
    }
    if (extraImages.length > 4) {
      throw Exception('At most four extra images are allowed.');
    }
    final operationId = const Uuid().v4();
    try {
      return await _submitAnimal(
        animal: animal,
        mainImage: mainImage,
        extraImages: extraImages,
        video: video,
        operationId: operationId,
        queueWhenUnavailable: true,
      );
    } on _AnimalResponseException catch (error) {
      throw Exception(error.message);
    }
  }

  Future<AnimalCreationResult> _submitAnimal({
    required AnimalModel animal,
    required XFile mainImage,
    required List<XFile> extraImages,
    required XFile? video,
    required String operationId,
    required bool queueWhenUnavailable,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/animals'),
    );
    final headers = await _authHeaders();
    if (headers['Authorization'] == null || headers['Authorization']!.isEmpty) {
      throw Exception('Please sign in to submit an animal listing.');
    }
    request.headers
      ..addAll(headers)
      ..['Idempotency-Key'] = operationId;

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
      request.fields['aiPredictedPrice'] = animal.aiPredictedPrice.toString();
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
    request.files.add(
      await AnimalMedia.createMultipartFile('mainImage', mainImage),
    );
    for (final image in extraImages) {
      request.files.add(
        await AnimalMedia.createMultipartFile('extraImages', image),
      );
    }
    if (video != null) {
      request.files.add(await AnimalMedia.createMultipartFile('video', video));
    }

    late final http.StreamedResponse response;
    try {
      response = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      if (queueWhenUnavailable) {
        return _saveOfflineDraft(
          animal: animal,
          mainImage: mainImage,
          extraImages: extraImages,
          video: video,
          operationId: operationId,
        );
      }
      rethrow;
    } on http.ClientException {
      if (queueWhenUnavailable) {
        return _saveOfflineDraft(
          animal: animal,
          mainImage: mainImage,
          extraImages: extraImages,
          video: video,
          operationId: operationId,
        );
      }
      rethrow;
    }

    late final String responseBody;
    try {
      responseBody = await response.stream.bytesToString();
    } on TimeoutException {
      if (queueWhenUnavailable) {
        return _saveOfflineDraft(
          animal: animal,
          mainImage: mainImage,
          extraImages: extraImages,
          video: video,
          operationId: operationId,
        );
      }
      rethrow;
    } on http.ClientException {
      if (queueWhenUnavailable) {
        return _saveOfflineDraft(
          animal: animal,
          mainImage: mainImage,
          extraImages: extraImages,
          video: video,
          operationId: operationId,
        );
      }
      rethrow;
    }
    if (response.statusCode >= 500 && queueWhenUnavailable) {
      return _saveOfflineDraft(
        animal: animal,
        mainImage: mainImage,
        extraImages: extraImages,
        video: video,
        operationId: operationId,
      );
    }
    Map<String, dynamic> data = {};
    if (responseBody.isNotEmpty) {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) data = decoded;
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      final animalId =
          data['animalId']?.toString() ??
          data['animal']?['id']?.toString() ??
          data['id']?.toString() ??
          '';
      if (animalId.isEmpty) {
        if (queueWhenUnavailable) {
          return _saveOfflineDraft(
            animal: animal,
            mainImage: mainImage,
            extraImages: extraImages,
            video: video,
            operationId: operationId,
          );
        }
        throw const _AnimalResponseException(
          502,
          'The server did not confirm the created animal listing.',
        );
      }
      await _removeDraftBestEffort(operationId);
      return AnimalCreationResult(
        animalId: animalId,
        message:
            data['message']?.toString() ??
            'Animal listing submitted for approval.',
        operationId: operationId,
      );
    }

    final message =
        data['error']?.toString() ??
        data['message']?.toString() ??
        'Failed to save animal listing.';
    throw _AnimalResponseException(response.statusCode, message);
  }

  static const _maximumOfflineMediaBytes = 2 * 1024 * 1024;

  Future<AnimalCreationResult> _saveOfflineDraft({
    required AnimalModel animal,
    required XFile mainImage,
    required List<XFile> extraImages,
    required XFile? video,
    required String operationId,
  }) async {
    if (extraImages.length > 4) {
      throw ArgumentError('At most four extra images are allowed.');
    }
    final userId = await _currentUserId();
    final drafts = await _readOfflineDrafts(userId);
    final existing = drafts.indexWhere(
      (draft) => draft.operationId == operationId,
    );
    final draft = await _buildOfflineDraft(
      operationId: operationId,
      animal: animal,
      mainImage: mainImage,
      extraImages: extraImages,
      video: video,
      createdAt: existing >= 0 ? drafts[existing].createdAt : DateTime.now(),
    );
    if (existing >= 0) {
      drafts[existing] = draft;
    } else {
      drafts.add(draft);
    }
    await _writeOfflineDrafts(userId, drafts);
    ConnectionMonitor.instance.setSyncStatus(
      status: SyncStatus.pending,
      pendingOperations: drafts.length,
    );
    return AnimalCreationResult(
      animalId: 'draft:$operationId',
      message: 'Saved locally as a draft. It is not published or approved.',
      isPendingSync: true,
      operationId: operationId,
    );
  }

  Future<String> _currentUserId() async {
    final preferences = await SharedPreferences.getInstance();
    final userId = preferences.getString('userId');
    if (userId == null || userId.isEmpty) {
      throw Exception(
        'Sign in while online before saving a private offline listing draft.',
      );
    }
    return userId;
  }

  String _draftStorageKey(String userId) => 'animal-drafts-$userId';

  Future<List<OfflineAnimalDraft>> getOfflineAnimalDrafts() async {
    final userId = await _currentUserId();
    return _readOfflineDrafts(userId);
  }

  Future<int> pendingOfflineAnimalDraftCount() async {
    final preferences = await SharedPreferences.getInstance();
    final userId = preferences.getString('userId');
    if (userId == null || userId.isEmpty) return 0;
    return (await _readOfflineDrafts(userId)).length;
  }

  Future<bool> hasFailedOfflineAnimalDrafts() async {
    final preferences = await SharedPreferences.getInstance();
    final userId = preferences.getString('userId');
    if (userId == null || userId.isEmpty) return false;
    final drafts = await _readOfflineDrafts(userId);
    return drafts.any(
      (draft) => draft.status == OfflineAnimalDraftStatus.failed,
    );
  }

  Future<List<OfflineAnimalDraft>> _readOfflineDrafts(String userId) async {
    final raw = await OfflineStore.read(_draftStorageKey(userId));
    if (raw == null) return [];
    if (raw is! List) {
      throw const FormatException('Offline animal draft storage is invalid.');
    }
    return raw
        .map(
          (item) =>
              OfflineAnimalDraft.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<void> _writeOfflineDrafts(
    String userId,
    List<OfflineAnimalDraft> drafts,
  ) async {
    await OfflineStore.write(
      _draftStorageKey(userId),
      drafts.map((draft) => draft.toJson()).toList(),
    );
  }

  Future<void> deleteOfflineAnimalDraft(String operationId) async {
    final userId = await _currentUserId();
    final drafts = await _readOfflineDrafts(userId);
    drafts.removeWhere((draft) => draft.operationId == operationId);
    await _writeOfflineDrafts(userId, drafts);
  }

  Future<int> retryOfflineAnimalDraft(String operationId) async {
    final userId = await _currentUserId();
    final drafts = await _readOfflineDrafts(userId);
    final index = drafts.indexWhere(
      (draft) => draft.operationId == operationId,
    );
    if (index < 0) throw StateError('Offline animal draft not found.');
    drafts[index] = drafts[index].copyWith(
      status: OfflineAnimalDraftStatus.pending,
      error: '',
    );
    await _writeOfflineDrafts(userId, drafts);
    return syncPendingAnimalDrafts();
  }

  Future<void> updateOfflineAnimalDraft({
    required String operationId,
    required AnimalModel animal,
    required XFile mainImage,
    List<XFile> extraImages = const [],
    XFile? video,
  }) async {
    if (extraImages.length > 4) {
      throw ArgumentError('At most four extra images are allowed.');
    }
    final userId = await _currentUserId();
    final drafts = await _readOfflineDrafts(userId);
    final index = drafts.indexWhere(
      (draft) => draft.operationId == operationId,
    );
    if (index < 0) throw StateError('Offline animal draft not found.');
    final replacement = await _buildOfflineDraft(
      operationId: operationId,
      animal: animal,
      mainImage: mainImage,
      extraImages: extraImages,
      video: video,
      createdAt: drafts[index].createdAt,
    );
    drafts[index] = replacement;
    await _writeOfflineDrafts(userId, drafts);
    ConnectionMonitor.instance.setSyncStatus(
      status: SyncStatus.pending,
      pendingOperations: drafts.length,
    );
  }

  Future<OfflineAnimalDraft> _buildOfflineDraft({
    required String operationId,
    required AnimalModel animal,
    required XFile mainImage,
    required List<XFile> extraImages,
    required XFile? video,
    required DateTime createdAt,
  }) async {
    final media = <XFile>[mainImage, ...extraImages, if (video != null) video];
    var totalBytes = 0;
    final encodedMedia = <XFile, Map<String, dynamic>>{};
    for (final file in media) {
      final bytes = await file.readAsBytes();
      totalBytes += bytes.length;
      if (totalBytes > _maximumOfflineMediaBytes) {
        throw Exception('Offline draft media must be 2 MB or smaller.');
      }
      encodedMedia[file] = {
        'name': file.name,
        'mimeType': file.mimeType,
        'bytes': base64Encode(bytes),
      };
    }
    return OfflineAnimalDraft(
      operationId: operationId,
      animal: animal,
      mainImage: encodedMedia[mainImage]!,
      extraImages: extraImages.map((file) => encodedMedia[file]!).toList(),
      video: video == null ? null : encodedMedia[video],
      createdAt: createdAt,
    );
  }

  Future<int> syncPendingAnimalDrafts() async {
    final userId = await _currentUserId();
    final drafts = await _readOfflineDrafts(userId);
    for (var index = 0; index < drafts.length; index++) {
      final draft = drafts[index];
      if (draft.status == OfflineAnimalDraftStatus.failed) continue;
      try {
        await _submitAnimal(
          animal: draft.animal,
          mainImage: draft.mainImageFile,
          extraImages: draft.extraImageFiles,
          video: draft.videoFile,
          operationId: draft.operationId,
          queueWhenUnavailable: false,
        );
        drafts.removeAt(index);
        index--;
        await _writeOfflineDrafts(userId, drafts);
      } on _AnimalResponseException catch (error) {
        if (error.statusCode >= 500) break;
        drafts[index] = draft.copyWith(
          status: OfflineAnimalDraftStatus.failed,
          error: error.message,
        );
        await _writeOfflineDrafts(userId, drafts);
      } on TimeoutException {
        break;
      } on http.ClientException {
        break;
      }
    }
    return drafts.length;
  }

  Future<void> _removeDraftBestEffort(String operationId) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final userId = preferences.getString('userId');
      if (userId == null || userId.isEmpty) {
        return;
      }
      final drafts = await _readOfflineDrafts(userId);
      drafts.removeWhere((draft) => draft.operationId == operationId);
      await _writeOfflineDrafts(userId, drafts);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Could not remove synced animal draft: $error');
      }
    }
  }

  // =========================================================
  // GET SINGLE ANIMAL
  // =========================================================

  Future<AnimalModel> getAnimal(String animalId) async {
    try {
      final response = await _client
          .get(
            Uri.parse('$baseUrl/animals/$animalId'),
            headers: await _jsonHeaders(),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 500) {
        final cached = await _readCachedAnimal(animalId);
        if (cached != null) return cached;
      }
      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 200) {
        final animalData = data['animal'] ?? data;
        final animal = AnimalModel.fromJson(
          Map<String, dynamic>.from(animalData),
        );
        await _cacheAnimal(animalId, animal);
        return animal;
      }

      if (response.statusCode == 404) {
        throw Exception('Animal not found');
      }

      throw Exception(
        data['error'] ?? data['message'] ?? 'Failed to get animal',
      );
    } on TimeoutException {
      final cached = await _readCachedAnimal(animalId);
      if (cached != null) return cached;
      throw Exception(
        'Animal details are unavailable offline and have not been saved yet.',
      );
    } on http.ClientException {
      final cached = await _readCachedAnimal(animalId);
      if (cached != null) return cached;
      throw Exception(
        'Animal details are unavailable offline and have not been saved yet.',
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
    String? cacheKey;
    try {
      try {
        cacheKey = await _animalListCacheKey({
          'status': status,
          'saleType': saleType,
          'type': type,
          'search': search,
          'limit': limit,
          'offset': offset,
          'publicOnly': publicOnly,
          'mine': mine,
        }, mine: mine);
      } catch (error) {
        if (kDebugMode) debugPrint('Could not prepare animal cache: $error');
      }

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

      final response = await _client
          .get(
            Uri.parse(
              '$baseUrl/animals',
            ).replace(queryParameters: queryParameters),
            headers: await _jsonHeaders(),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 500 && cacheKey != null) {
        final cached = await _readCachedAnimalList(cacheKey);
        if (cached != null) return cached;
      }
      final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode == 200) {
        final List animals = data['animals'] ?? [];

        final parsed =
            animals
                .map(
                  (animal) =>
                      AnimalModel.fromJson(Map<String, dynamic>.from(animal)),
                )
                .toList();
        if (cacheKey != null) await _cacheAnimalList(cacheKey, parsed);
        return parsed;
      }

      throw Exception(
        data['error'] ?? data['message'] ?? 'Failed to get animals',
      );
    } on TimeoutException {
      final cached =
          cacheKey == null ? null : await _readCachedAnimalList(cacheKey);
      if (cached != null) return cached;
      throw Exception(
        'Animal listings are unavailable offline and have not been saved yet.',
      );
    } on http.ClientException {
      final cached =
          cacheKey == null ? null : await _readCachedAnimalList(cacheKey);
      if (cached != null) return cached;
      throw Exception(
        'Animal listings are unavailable offline and have not been saved yet.',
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

  Future<String> _animalListCacheKey(
    Map<String, Object?> query, {
    required bool mine,
  }) async {
    var scope = 'public';
    if (mine) {
      final preferences = await SharedPreferences.getInstance();
      scope = preferences.getString('userId') ?? 'unknown-user';
    }
    return 'animal-list-$scope-${Uri.encodeComponent(jsonEncode(query))}';
  }

  Future<String> _animalDetailCacheKey(String animalId) async {
    final preferences = await SharedPreferences.getInstance();
    final userId = preferences.getString('userId');
    final scope = userId == null || userId.isEmpty ? 'public' : userId;
    return 'animal-detail-$scope-$animalId';
  }

  Future<void> _cacheAnimalList(String key, List<AnimalModel> animals) async {
    try {
      await OfflineStore.write(
        key,
        animals.map((animal) => animal.toJson()).toList(),
      );
    } catch (error) {
      if (kDebugMode) debugPrint('Could not cache animal listings: $error');
    }
  }

  Future<List<AnimalModel>?> _readCachedAnimalList(String key) async {
    Object? cached;
    try {
      cached = await OfflineStore.read(key);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Could not read cached animal listings: $error');
      }
      return null;
    }
    if (cached == null) return null;
    if (cached is! List) {
      await OfflineStore.remove(key);
      return null;
    }
    try {
      return cached
          .map((item) => AnimalModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } on TypeError {
      await OfflineStore.remove(key);
      return null;
    } on FormatException {
      await OfflineStore.remove(key);
      return null;
    }
  }

  Future<void> _cacheAnimal(String animalId, AnimalModel animal) async {
    try {
      await OfflineStore.write(
        await _animalDetailCacheKey(animalId),
        animal.toJson(),
      );
    } catch (error) {
      if (kDebugMode) debugPrint('Could not cache animal details: $error');
    }
  }

  Future<AnimalModel?> _readCachedAnimal(String animalId) async {
    String key;
    Object? cached;
    try {
      key = await _animalDetailCacheKey(animalId);
      cached = await OfflineStore.read(key);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Could not read cached animal details: $error');
      }
      return null;
    }
    if (cached == null) return null;
    if (cached is! Map) {
      await OfflineStore.remove(key);
      return null;
    }
    try {
      return AnimalModel.fromJson(Map<String, dynamic>.from(cached));
    } on TypeError {
      await OfflineStore.remove(key);
      return null;
    } on FormatException {
      await OfflineStore.remove(key);
      return null;
    }
  }
}
