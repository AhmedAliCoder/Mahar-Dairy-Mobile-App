import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/providers/animal_provider.dart';

void main() {
  test('loads animals and updates state from the API callback', () async {
    final provider = AnimalProvider(
      fetchAnimals: ({
        String? status,
        String? saleType,
        String? type,
        String? search,
        int limit = 20,
        int offset = 0,
        bool publicOnly = true,
      }) async {
        return [
          AnimalModel(
            id: 'animal-1',
            ownerId: 'owner-1',
            animalType: 'Cow',
            breed: 'Sahiwal',
            gender: 'Female',
            age: '2 years',
            color: 'Brown',
            weight: '350 kg',
            health: 'Good',
            vaccinationStatus: '',
            vaccinationDetails: '',
            milk: '12 L',
            lactation: '',
            breedingInfo: '',
            saleType: 'auction',
            startPrice: '250000',
            bidIncrement: '1000',
            auctionDuration: '7',
            auctionStartDateTime: null,
            auctionEndDateTime: null,
            fixedPrice: '',
            city: 'Nawabshah',
            area: 'Market',
            description: 'Healthy cow',
            mainImage: 'https://example.com/cow.jpg',
            extraImages: const [],
            videoUrl: '',
            status: 'approved',
            aiPredictedHealth: 'Excellent',
            aiHealthConfidence: 0.79,
            aiHealthModelVersion: 'livestock-health-rf-test',
            aiHealthPredictionDate: DateTime.utc(2026, 11, 6),
          ),
        ];
      },
    );

    await provider.loadAnimals(publicOnly: true);

    expect(provider.animals.length, 1);
    expect(provider.errorMessage, isNull);
    expect(provider.animals.first.id, 'animal-1');
    expect(provider.animals.first.aiPredictedHealth, 'Excellent');
    expect(provider.animals.first.aiHealthConfidence, 0.79);
  });

  test('stores the fetch error when the API call fails', () async {
    final provider = AnimalProvider(
      fetchAnimals: ({
        String? status,
        String? saleType,
        String? type,
        String? search,
        int limit = 20,
        int offset = 0,
        bool publicOnly = true,
      }) async {
        throw Exception('Network unavailable');
      },
    );

    await provider.loadAnimals();

    expect(provider.animals, isEmpty);
    expect(provider.errorMessage, contains('Network unavailable'));
  });

  test('removes a listing from the pending queue after moderation', () async {
    String? actionSent;
    final provider = AnimalProvider(
      fetchAnimals:
          ({
            String? status,
            String? saleType,
            String? type,
            String? search,
            int limit = 20,
            int offset = 0,
            bool publicOnly = true,
          }) async => [_animal()],
      moderateAnimal: ({
        required String animalId,
        required String action,
        String note = '',
      }) async {
        actionSent = action;
      },
    );
    await provider.loadAnimals(publicOnly: false, status: 'pending');

    await provider.moderateAnimal(animalId: 'animal-1', action: 'approve');

    expect(actionSent, 'approve');
    expect(provider.animals, isEmpty);
  });

  test('sets loading and refresh states while requests are pending', () async {
    final completer = Completer<List<AnimalModel>>();
    final provider = AnimalProvider(
      fetchAnimals:
          ({
            String? status,
            String? saleType,
            String? type,
            String? search,
            int limit = 20,
            int offset = 0,
            bool publicOnly = true,
          }) => completer.future,
    );

    final initialLoad = provider.loadAnimals();
    expect(provider.isLoading, isTrue);
    expect(provider.isRefreshing, isFalse);
    completer.complete([_animal()]);
    await initialLoad;

    final refreshCompleter = Completer<List<AnimalModel>>();
    final refreshingProvider = AnimalProvider(
      fetchAnimals:
          ({
            String? status,
            String? saleType,
            String? type,
            String? search,
            int limit = 20,
            int offset = 0,
            bool publicOnly = true,
          }) => refreshCompleter.future,
    )..animals = [_animal()];

    final refresh = refreshingProvider.loadAnimals(refresh: true);
    expect(refreshingProvider.isLoading, isFalse);
    expect(refreshingProvider.isRefreshing, isTrue);
    expect(refreshingProvider.animals, hasLength(1));
    refreshCompleter.complete([_animal().copyWith(id: 'refreshed-animal')]);
    await refresh;
    expect(refreshingProvider.isRefreshing, isFalse);
    expect(refreshingProvider.animals.single.id, 'refreshed-animal');
  });

  test('keeps pending listings when moderation fails', () async {
    final provider = AnimalProvider(
      fetchAnimals:
          ({
            String? status,
            String? saleType,
            String? type,
            String? search,
            int limit = 20,
            int offset = 0,
            bool publicOnly = true,
          }) async => [_animal()],
      moderateAnimal: ({
        required String animalId,
        required String action,
        String note = '',
      }) async {
        throw Exception('You do not have permission.');
      },
    );
    await provider.loadAnimals(publicOnly: false, status: 'pending');

    await expectLater(
      provider.moderateAnimal(animalId: 'animal-1', action: 'approve'),
      throwsA(isA<Exception>()),
    );

    expect(provider.animals, hasLength(1));
    expect(provider.animals.single.id, 'animal-1');
  });
}

AnimalModel _animal() => const AnimalModel(
  id: 'animal-1',
  ownerId: 'owner-1',
  animalType: 'Cow',
  breed: 'Sahiwal',
  gender: 'Female',
  age: '2 years',
  color: 'Brown',
  weight: '350 kg',
  health: 'Good',
  vaccinationStatus: '',
  vaccinationDetails: '',
  milk: '12 L',
  lactation: '',
  breedingInfo: '',
  saleType: 'auction',
  startPrice: '250000',
  bidIncrement: '1000',
  auctionDuration: '7',
  auctionStartDateTime: null,
  auctionEndDateTime: null,
  fixedPrice: '',
  city: 'Nawabshah',
  area: 'Market',
  description: 'Healthy cow',
  mainImage: 'https://example.com/cow.jpg',
  extraImages: [],
  videoUrl: '',
  status: 'pending',
);
