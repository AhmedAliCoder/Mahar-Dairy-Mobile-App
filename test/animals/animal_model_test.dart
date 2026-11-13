import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';

void main() {
  test(
    'parses an API animal including optional media and auction end time',
    () {
      final createdAt = DateTime.utc(2026, 10, 18, 9, 30);
      final auctionEndAt = DateTime.utc(2026, 10, 25, 9, 30);
      final animal = AnimalModel.fromJson({
        'id': 'animal-1',
        'ownerId': 'seller-1',
        'animalType': 'Cow',
        'breed': 'Sahiwal',
        'gender': 'Female',
        'age': '3 years',
        'color': 'Brown',
        'weight': '400 kg',
        'health': 'Good',
        'vaccinationStatus': 'Vaccinated',
        'vaccinationDetails': 'Annual booster',
        'milk': '10 litres',
        'lactation': 'Second lactation',
        'breedingInfo': 'Healthy',
        'saleType': 'auction',
        'startPrice': '250000.00',
        'bidIncrement': '1000.00',
        'auctionDuration': 7,
        'auctionEndAt': auctionEndAt.toIso8601String(),
        'fixedPrice': '',
        'city': 'Nawabshah',
        'area': 'Market',
        'description': 'Healthy animal',
        'mainImage': '/uploads/main.jpg',
        'extraImages': ['/uploads/side.jpg'],
        'videoUrl': '/uploads/animal.mp4',
        'status': 'approved',
        'moderationNote': '',
        'createdAt': createdAt.toIso8601String(),
        'aiPredictedPrice': 185000,
        'aiModelVersion': 'livestock-price-rf-1a75c66',
        'aiPredictionDate': '2026-11-06T10:00:00.000Z',
        'aiPredictedHealth': 'Excellent',
        'aiHealthConfidence': 0.79,
        'aiHealthModelVersion': 'livestock-health-rf-test',
        'aiHealthPredictionDate': '2026-11-06T10:05:00.000Z',
      });

      expect(animal.toJson(), {
        'id': 'animal-1',
        'ownerId': 'seller-1',
        'animalType': 'Cow',
        'breed': 'Sahiwal',
        'gender': 'Female',
        'age': '3 years',
        'color': 'Brown',
        'weight': '400 kg',
        'health': 'Good',
        'vaccinationStatus': 'Vaccinated',
        'vaccinationDetails': 'Annual booster',
        'milk': '10 litres',
        'lactation': 'Second lactation',
        'breedingInfo': 'Healthy',
        'saleType': 'auction',
        'startPrice': '250000.00',
        'bidIncrement': '1000.00',
        'auctionDuration': '7',
        'auctionStartDateTime': null,
        'auctionEndDateTime': auctionEndAt.toIso8601String(),
        'fixedPrice': '',
        'discountPrice': '',
        'city': 'Nawabshah',
        'area': 'Market',
        'description': 'Healthy animal',
        'mainImage': '/uploads/main.jpg',
        'extraImages': ['/uploads/side.jpg'],
        'videoUrl': '/uploads/animal.mp4',
        'status': 'approved',
        'moderationNote': '',
        'createdAt': createdAt.toIso8601String(),
        'aiPredictedPrice': 185000,
        'aiModelVersion': 'livestock-price-rf-1a75c66',
        'aiPredictionDate': '2026-11-06T10:00:00.000Z',
        'aiPredictedHealth': 'Excellent',
        'aiHealthConfidence': 0.79,
        'aiHealthModelVersion': 'livestock-health-rf-test',
        'aiHealthPredictionDate': '2026-11-06T10:05:00.000Z',
      });
      expect(animal.aiPredictedPrice, 185000);
      expect(animal.aiModelVersion, 'livestock-price-rf-1a75c66');
      expect(animal.aiPredictionDate, DateTime.utc(2026, 11, 6, 10));
      expect(animal.aiPredictedHealth, 'Excellent');
      expect(animal.aiHealthConfidence, 0.79);
      expect(animal.aiHealthModelVersion, 'livestock-health-rf-test');
      expect(animal.aiHealthPredictionDate, DateTime.utc(2026, 11, 6, 10, 5));
    },
  );

  test(
    'parses health prediction responses and rejects invalid probability',
    () {
      final prediction = AnimalHealthPrediction.fromJson({
        'aiPredictedHealth': 'Good',
        'aiHealthConfidence': 0.62,
        'aiHealthModelVersion': 'livestock-health-rf-test',
        'aiHealthPredictionDate': '2026-11-06T10:05:00.000Z',
        'requestId': 'health-1',
      });

      expect(prediction.predictedHealth, 'Good');
      expect(prediction.confidence, 0.62);
      expect(prediction.requestId, 'health-1');
      expect(
        () => AnimalHealthPrediction.fromJson({
          'aiPredictedHealth': 'Good',
          'aiHealthConfidence': 1.2,
        }),
        throwsFormatException,
      );
    },
  );

  test(
    'serializes model fields and nullable timestamps to API-compatible JSON',
    () {
      final createdAt = DateTime.utc(2026, 10, 18);
      final auctionEndAt = DateTime.utc(2026, 10, 25);
      final animal = _animal().copyWith(
        createdAt: createdAt,
        auctionEndDateTime: auctionEndAt,
      );

      final json = animal.toJson();

      expect(json, {
        'id': 'animal-1',
        'ownerId': 'seller-1',
        'animalType': 'Cow',
        'breed': 'Sahiwal',
        'gender': 'Female',
        'age': '3 years',
        'color': 'Brown',
        'weight': '400 kg',
        'health': 'Good',
        'vaccinationStatus': '',
        'vaccinationDetails': '',
        'milk': '10 litres',
        'lactation': '',
        'breedingInfo': '',
        'saleType': 'auction',
        'startPrice': '250000.00',
        'bidIncrement': '1000.00',
        'auctionDuration': '7',
        'auctionStartDateTime': null,
        'auctionEndDateTime': auctionEndAt.toIso8601String(),
        'fixedPrice': '',
        'discountPrice': '',
        'city': 'Nawabshah',
        'area': 'Market',
        'description': 'Healthy animal',
        'mainImage': '/uploads/main.jpg',
        'extraImages': ['/uploads/side.jpg'],
        'videoUrl': '/uploads/animal.mp4',
        'status': 'approved',
        'moderationNote': '',
        'createdAt': createdAt.toIso8601String(),
      });
    },
  );

  test('missing optional values use documented model defaults', () {
    final animal = AnimalModel.fromJson({
      'id': 'animal-2',
      'animalType': 'Buffalo',
    });

    expect(animal.ownerId, '');
    expect(animal.breed, '');
    expect(animal.saleType, 'auction');
    expect(animal.startPrice, '');
    expect(animal.auctionDuration, '');
    expect(animal.extraImages, isEmpty);
    expect(animal.videoUrl, '');
    expect(animal.status, 'pending');
    expect(animal.moderationNote, '');
    expect(animal.createdAt, isNull);
  });

  test('fixed-price listings use a valid discount as the sale price', () {
    final animal = AnimalModel.fromJson({
      'saleType': 'fixed',
      'fixedPrice': '150000',
      'discountPrice': '140000',
    });

    expect(animal.salePrice, '140000');
    expect(animal.copyWith(discountPrice: '').salePrice, '150000');
  });

  test('malformed optional dates and media values do not crash parsing', () {
    final animal = AnimalModel.fromJson({
      'auctionEndAt': 'not-a-date',
      'createdAt': 'not-a-date',
      'extraImages': 'not-an-array',
    });

    expect(animal.auctionEndDateTime, isNull);
    expect(animal.createdAt, isNull);
    expect(animal.extraImages, isEmpty);
  });

  test('parses and serializes calf details', () {
    final animal = AnimalModel.fromJson({
      'calves': [
        {
          'gender': 'Female',
          'color': 'Brown',
          'age': '6 months',
          'weight': '80 kg',
          'health': 'Good',
        },
      ],
    });

    expect(animal.calves, hasLength(1));
    expect(animal.calves.single.gender, 'Female');
    expect(animal.calves.single.color, 'Brown');
    expect(animal.toJson()['calves'], [
      {
        'gender': 'Female',
        'color': 'Brown',
        'age': '6 months',
        'weight': '80 kg',
        'health': 'Good',
      },
    ]);
  });

  test('ignores malformed optional calf JSON', () {
    final animal = AnimalModel.fromJson({'calves': 'invalid json'});

    expect(animal.calves, isEmpty);
  });

  test(
    'empty model supplies blank required fields and default auction type',
    () {
      final animal = AnimalModel.empty();

      expect(animal.id, isEmpty);
      expect(animal.animalType, isEmpty);
      expect(animal.breed, isEmpty);
      expect(animal.gender, isEmpty);
      expect(animal.description, isEmpty);
      expect(animal.saleType, 'auction');
    },
  );
}

AnimalModel _animal() => const AnimalModel(
  id: 'animal-1',
  ownerId: 'seller-1',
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
  saleType: 'auction',
  startPrice: '250000.00',
  bidIncrement: '1000.00',
  auctionDuration: '7',
  auctionStartDateTime: null,
  auctionEndDateTime: null,
  fixedPrice: '',
  city: 'Nawabshah',
  area: 'Market',
  description: 'Healthy animal',
  mainImage: '/uploads/main.jpg',
  extraImages: ['/uploads/side.jpg'],
  videoUrl: '/uploads/animal.mp4',
  status: 'approved',
);
