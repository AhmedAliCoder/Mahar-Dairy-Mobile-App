import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('scopes public fetches to approved listings', () async {
    late Uri requestedUri;
    final client = MockClient((request) async {
      requestedUri = request.url;
      return http.Response(
        jsonEncode({
          'animals': [_animalJson(id: 'animal-1', status: 'approved')],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);
    final repository = AnimalRepository(
      client: client,
      apiBaseUrl: 'http://localhost:5000',
      jsonHeaders: () async => {'Content-Type': 'application/json'},
    );

    final animals = await repository.fetchAnimals(
      publicOnly: true,
      status: 'pending',
      saleType: 'auction',
      search: 'Sahiwal',
      limit: 10,
      offset: 20,
    );

    expect(requestedUri.queryParameters['status'], 'approved');
    expect(requestedUri.queryParameters['saleType'], 'auction');
    expect(requestedUri.queryParameters['search'], 'Sahiwal');
    expect(requestedUri.queryParameters['limit'], '10');
    expect(requestedUri.queryParameters['offset'], '20');
    expect(animals, hasLength(1));
    expect(animals.single.id, 'animal-1');
    expect(animals.single.status, 'approved');
  });

  test(
    'mine=true requests the authenticated owner listing without public status',
    () async {
      late Uri requestedUri;
      late http.Request sentRequest;
      final client = MockClient((request) async {
        requestedUri = request.url;
        sentRequest = request;
        return http.Response(
          jsonEncode({
            'animals': [_animalJson(id: 'mine-1', status: 'pending')],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);
      final repository = AnimalRepository(
        client: client,
        apiBaseUrl: 'http://localhost:5000',
        jsonHeaders:
            () async => {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer owner-token',
            },
      );

      final animals = await repository.fetchAnimals(
        mine: true,
        publicOnly: false,
      );

      expect(requestedUri.queryParameters['mine'], 'true');
      expect(requestedUri.queryParameters.containsKey('status'), isFalse);
      expect(sentRequest.headers['authorization'], 'Bearer owner-token');
      expect(animals.single.status, 'pending');
    },
  );

  test('loads an animal detail from the API response envelope', () async {
    late Uri requestedUri;
    final client = MockClient((request) async {
      requestedUri = request.url;
      return http.Response(
        jsonEncode({'animal': _animalJson(id: 'animal-detail')}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    addTearDown(client.close);
    final repository = AnimalRepository(
      client: client,
      apiBaseUrl: 'http://localhost:5000',
      jsonHeaders: () async => {'Content-Type': 'application/json'},
    );

    final animal = await repository.getAnimal('animal-detail');

    expect(requestedUri.path, '/api/animals/animal-detail');
    expect(animal.id, 'animal-detail');
    expect(animal.auctionEndDateTime, DateTime.utc(2026, 10, 25));
  });

  test(
    'serves previously loaded animal lists and details while offline',
    () async {
      var offline = false;
      final client = MockClient((request) async {
        if (offline) throw http.ClientException('Network unavailable.');
        if (request.url.path.endsWith('/animal-cached')) {
          return http.Response(
            jsonEncode({'animal': _animalJson(id: 'animal-cached')}),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'animals': [_animalJson(id: 'animal-cached', status: 'approved')],
          }),
          200,
        );
      });
      addTearDown(client.close);
      final repository = AnimalRepository(
        client: client,
        apiBaseUrl: 'http://localhost:5000',
        jsonHeaders: () async => {'Content-Type': 'application/json'},
      );

      expect(await repository.fetchAnimals(), hasLength(1));
      expect((await repository.getAnimal('animal-cached')).id, 'animal-cached');
      offline = true;

      final cachedList = await repository.fetchAnimals();
      final cachedDetail = await repository.getAnimal('animal-cached');
      expect(cachedList.single.id, 'animal-cached');
      expect(cachedDetail.id, 'animal-cached');
    },
  );

  test('reports a missing animal detail returned by the API', () async {
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode({'error': 'Animal not found.'}),
        404,
        headers: {'content-type': 'application/json'},
      ),
    );
    addTearDown(client.close);
    final repository = AnimalRepository(
      client: client,
      apiBaseUrl: 'http://localhost:5000',
      jsonHeaders: () async => {'Content-Type': 'application/json'},
    );

    await expectLater(
      repository.getAnimal('missing'),
      throwsA(
        predicate((error) => error.toString().contains('Animal not found')),
      ),
    );
  });

  test('loads the current bid and minimum next bid summary', () async {
    late Uri requestedUri;
    final client = MockClient((request) async {
      requestedUri = request.url;
      return http.Response(
        jsonEncode({
          'currentHighestBid': 120,
          'minimumNextBid': 2120,
          'biddingAllowed': true,
          'bids': [],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);
    final repository = AnimalRepository(
      client: client,
      apiBaseUrl: 'http://localhost:5000',
      jsonHeaders: () async => {'Content-Type': 'application/json'},
    );

    final summary = await repository.getBidSummary('animal-1');

    expect(requestedUri.path, '/api/animals/animal-1/bids');
    expect(summary['currentHighestBid'], 120);
    expect(summary['minimumNextBid'], 2120);
    expect(summary['biddingAllowed'], true);
  });

  test('requests a model-backed animal price prediction', () async {
    late http.Request sentRequest;
    final client = MockClient((request) async {
      sentRequest = request;
      return http.Response(
        jsonEncode({
          'aiPredictedPrice': 185000,
          'aiModelVersion': 'livestock-price-rf-1a75c66',
          'aiPredictionDate': '2026-11-06T10:00:00.000Z',
          'requestId': 'prediction-1',
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);
    final repository = AnimalRepository(
      client: client,
      apiBaseUrl: 'http://localhost:5000',
      jsonHeaders:
          () async => {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer token',
          },
    );

    final prediction = await repository.predictAnimalPrice(
      animalType: 'Cow',
      breed: 'Sahiwal',
      age: '3',
      weight: '400',
      location: 'Karachi',
      requestId: 'prediction-1',
    );

    expect(sentRequest.method, 'POST');
    expect(sentRequest.url.path, '/api/animals/price-prediction');
    expect(sentRequest.headers['authorization'], 'Bearer token');
    expect(jsonDecode(sentRequest.body), {
      'animalType': 'Cow',
      'breed': 'Sahiwal',
      'age': '3',
      'weight': '400',
      'location': 'Karachi',
      'requestId': 'prediction-1',
    });
    expect(prediction.predictedPrice, 185000);
    expect(prediction.modelVersion, 'livestock-price-rf-1a75c66');
  });

  test('requests an authenticated model-backed health prediction', () async {
    late http.Request sentRequest;
    final client = MockClient((request) async {
      sentRequest = request;
      return http.Response(
        jsonEncode({
          'aiPredictedHealth': 'Excellent',
          'aiHealthConfidence': 0.79,
          'aiHealthModelVersion': 'livestock-health-rf-test',
          'aiHealthPredictionDate': '2026-11-06T10:00:00.000Z',
          'requestId': 'health-1',
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    addTearDown(client.close);
    final repository = AnimalRepository(
      client: client,
      apiBaseUrl: 'http://localhost:5000',
      jsonHeaders:
          () async => {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer test-token',
          },
    );

    final prediction = await repository.predictAnimalHealth(
      animalType: 'Cow',
      breed: 'Sahiwal',
      age: '3 years',
      weight: '400 kg',
      location: 'Karachi',
      requestId: 'health-1',
    );

    expect(sentRequest.method, 'POST');
    expect(sentRequest.url.path, '/api/animals/health-prediction');
    expect(sentRequest.headers['authorization'], 'Bearer test-token');
    expect(jsonDecode(sentRequest.body), {
      'animalType': 'Cow',
      'breed': 'Sahiwal',
      'age': '3 years',
      'weight': '400 kg',
      'location': 'Karachi',
      'requestId': 'health-1',
    });
    expect(prediction.predictedHealth, 'Excellent');
    expect(prediction.confidence, 0.79);
  });

  test(
    'sends an authenticated multipart create request with optional media',
    () async {
      late http.Request sentRequest;
      final client = MockClient((request) async {
        sentRequest = request;
        return http.Response(
          jsonEncode({
            'animalId': 'animal-123',
            'message': 'Listing submitted for Owner approval.',
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);
      final repository = AnimalRepository(
        client: client,
        apiBaseUrl: 'http://localhost:5000',
        authHeaders: () async => {'Authorization': 'Bearer test-auth'},
      );

      final result = await repository.saveAnimal(
        animal: _animal().copyWith(
          calves: const [
            AnimalCalf(
              gender: 'Female',
              color: 'Brown',
              age: '6 months',
              weight: '80 kg',
              health: 'Good',
            ),
          ],
          aiPredictedPrice: 472538.58,
          aiModelVersion: 'livestock-price-rf-1a75c66',
          aiPredictionDate: DateTime.utc(2026, 11, 20),
          aiPredictedHealth: 'Good',
          aiHealthConfidence: 0.82,
          aiHealthModelVersion: 'livestock-health-rf-test',
          aiHealthPredictionDate: DateTime.utc(2026, 11, 20),
        ),
        mainImage: XFile.fromData(
          Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]),
          name: 'picked-image',
          mimeType: 'application/octet-stream',
        ),
        extraImages: [
          await _xFile('side.jpg', [0xff, 0xd8, 0xff, 0xe0]),
        ],
        video: await _xFile('animal.mp4', [
          0,
          0,
          0,
          24,
          0x66,
          0x74,
          0x79,
          0x70,
        ]),
      );

      final body = String.fromCharCodes(sentRequest.bodyBytes);
      expect(result.animalId, 'animal-123');
      expect(result.message, 'Listing submitted for Owner approval.');
      expect(sentRequest.method, 'POST');
      expect(sentRequest.url.path, '/api/animals');
      expect(sentRequest.headers['authorization'], startsWith('Bearer '));
      expect(body, contains('name="animalType"'));
      expect(body, contains('name="calves"'));
      expect(body, contains('name="aiPredictedPrice"'));
      expect(body, contains('472538.58'));
      expect(body, contains('name="aiModelVersion"'));
      expect(body, contains('livestock-price-rf-1a75c66'));
      expect(body, contains('name="aiPredictionDate"'));
      expect(body, contains('name="aiPredictedHealth"'));
      expect(body, contains('name="aiHealthConfidence"'));
      expect(body, contains('name="aiHealthModelVersion"'));
      expect(body, isNot(contains('name="bidIncrement"')));
      expect(body, contains('"gender":"Female"'));
      expect(body, contains('name="mainImage"'));
      expect(body, contains('filename="animal_image.jpg"'));
      expect(body, contains(String.fromCharCodes([0xff, 0xd8, 0xff, 0xe0])));
      expect(body, contains('name="extraImages"'));
      expect(body, contains('name="video"'));
      expect(body, contains('content-type: image/jpeg'));
      expect(body, contains('content-type: video/mp4'));
      expect(body, isNot(contains('test-user-001')));
    },
  );

  test(
    'does not send a create request without an authenticated token',
    () async {
      var requestCount = 0;
      final client = MockClient((request) async {
        requestCount++;
        return http.Response('{}', 201);
      });
      addTearDown(client.close);
      final repository = AnimalRepository(
        client: client,
        apiBaseUrl: 'http://localhost:5000',
        authHeaders: () async => {},
      );

      await expectLater(
        repository.saveAnimal(
          animal: _animal(),
          mainImage: await _xFile('cow.jpg', [0xff, 0xd8, 0xff, 0xe0]),
        ),
        throwsA(
          predicate((error) => error.toString().contains('Please sign in')),
        ),
      );
      expect(requestCount, 0);
    },
  );

  test(
    'stores a local draft when animal creation receives a server failure',
    () async {
      SharedPreferences.setMockInitialValues({'userId': 'seller-1'});
      final client = MockClient(
        (request) async => http.Response(
          jsonEncode({'error': 'An unexpected server error occurred.'}),
          500,
          headers: {'content-type': 'application/json'},
        ),
      );
      addTearDown(client.close);
      final repository = AnimalRepository(
        client: client,
        apiBaseUrl: 'http://localhost:5000',
        authHeaders: () async => {'Authorization': 'Bearer test-auth'},
      );

      final result = await repository.saveAnimal(
        animal: _animal(),
        mainImage: await _xFile('cow.jpg', [0xff, 0xd8, 0xff, 0xe0]),
      );
      expect(result.isPendingSync, isTrue);
      expect(await repository.getOfflineAnimalDrafts(), hasLength(1));
    },
  );

  test(
    'sends authenticated moderation requests and surfaces authorization errors',
    () async {
      late http.Request sentRequest;
      final client = MockClient((request) async {
        sentRequest = request;
        return http.Response(
          jsonEncode({'error': 'You do not have permission.'}),
          403,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);
      final repository = AnimalRepository(
        client: client,
        apiBaseUrl: 'http://localhost:5000',
        jsonHeaders:
            () async => {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer test-token',
            },
      );

      await expectLater(
        repository.moderateAnimal(
          animalId: 'animal-123',
          action: 'reject',
          note: 'Listing details need correction.',
        ),
        throwsA(predicate((error) => error.toString().contains('permission'))),
      );

      expect(sentRequest.method, 'POST');
      expect(sentRequest.url.path, '/api/animals/animal-123/moderate');
      expect(sentRequest.headers['authorization'], 'Bearer test-token');
      expect(jsonDecode(sentRequest.body), {
        'action': 'reject',
        'note': 'Listing details need correction.',
      });
    },
  );
}

AnimalModel _animal() => const AnimalModel(
  id: '',
  ownerId: '',
  animalType: 'Cow',
  breed: 'Sahiwal',
  gender: 'Female',
  age: '3 years',
  color: 'Brown',
  weight: '400 kg',
  health: 'Good',
  vaccinationStatus: '',
  vaccinationDetails: '',
  milk: '10 litres',
  lactation: '',
  breedingInfo: '',
  saleType: 'fixed',
  startPrice: '',
  bidIncrement: '',
  auctionDuration: '',
  auctionStartDateTime: null,
  auctionEndDateTime: null,
  fixedPrice: '250000',
  city: 'Nawabshah',
  area: '',
  description: 'Healthy animal',
  mainImage: '',
  extraImages: [],
  videoUrl: '',
);

Map<String, dynamic> _animalJson({
  required String id,
  String status = 'pending',
}) => {
  'id': id,
  'ownerId': 'owner-1',
  'animalType': 'Cow',
  'breed': 'Sahiwal',
  'gender': 'Female',
  'age': '2 years',
  'color': 'Brown',
  'weight': '350 kg',
  'health': 'Good',
  'milk': '12 L',
  'saleType': 'auction',
  'startPrice': '250000',
  'bidIncrement': '1000',
  'auctionDuration': '7',
  'auctionEndAt': '2026-10-25T00:00:00.000Z',
  'fixedPrice': '',
  'city': 'Nawabshah',
  'area': 'Market',
  'description': 'Healthy cow',
  'mainImage': '/uploads/cow.jpg',
  'extraImages': ['/uploads/side.jpg'],
  'videoUrl': '',
  'status': status,
  'moderationNote': '',
  'createdAt': '2026-10-18T00:00:00.000Z',
};

Future<XFile> _xFile(String name, List<int> bytes) async {
  final directory = await Directory.systemTemp.createTemp('animal-api-test-');
  addTearDown(() => directory.delete(recursive: true));
  final file = File('${directory.path}${Platform.pathSeparator}$name');
  await file.writeAsBytes(Uint8List.fromList(bytes));
  return XFile(file.path);
}
