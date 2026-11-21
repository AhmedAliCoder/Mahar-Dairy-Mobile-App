import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';
import 'package:mahar_dairy_farm/animals/cattle_detail_screen.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/shortdetail_animal_card.dart';

void main() {
  testWidgets('Add Animal shows the AI estimate state before submission', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AddAnimalScreen()));

    expect(find.text('AI Price Prediction'), findsOneWidget);
    expect(find.text('AI Health Prediction'), findsOneWidget);
    expect(find.textContaining('trained model'), findsOneWidget);
    expect(find.textContaining('veterinary examination'), findsOneWidget);
  });

  testWidgets('price prediction errors can be retried with current inputs', (
    tester,
  ) async {
    final requestBodies = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/price-prediction')) {
        final body = Map<String, dynamic>.from(jsonDecode(request.body));
        requestBodies.add(body);
        if (requestBodies.length == 1) {
          return http.Response(
            jsonEncode({'error': 'Prediction service is warming up.'}),
            503,
          );
        }
        return http.Response(
          jsonEncode({
            'aiPredictedPrice': 472538.58,
            'aiModelVersion': 'livestock-price-rf-1a75c66',
            'aiPredictionDate': '2026-11-06T10:00:00.000Z',
            'requestId': body['requestId'],
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({'error': 'Health prediction unavailable.'}),
        503,
      );
    });
    addTearDown(client.close);
    final repository = AnimalRepository(
      client: client,
      apiBaseUrl: 'http://localhost:5000',
      jsonHeaders: () async => {'Content-Type': 'application/json'},
    );

    await tester.pumpWidget(
      MaterialApp(home: AddAnimalScreen(animalRepository: repository)),
    );
    final animalType = find.byType(DropdownButtonFormField<String>).first;
    await tester.ensureVisible(animalType);
    await tester.tap(animalType);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cow').last);
    await tester.pump();

    Future<void> enterField(String label, String value) async {
      final field = find.bySemanticsLabel(label);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pump();
    }

    await enterField('Breed', 'Sahiwal');
    await enterField('Age (Years)', '4');
    await enterField('Weight (Kg)', '370');
    await enterField('City / Location', 'Karachi');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Prediction service is warming up.'),
      findsOneWidget,
    );
    expect(find.text('Retry prediction'), findsOneWidget);
    expect(requestBodies, hasLength(1));

    final retry = find.text('Retry prediction');
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();

    expect(requestBodies, hasLength(2));
    expect(requestBodies.last, containsPair('animalType', 'Cow'));
    expect(requestBodies.last, containsPair('breed', 'Sahiwal'));
    expect(requestBodies.last, containsPair('age', '4'));
    expect(requestBodies.last, containsPair('weight', '370'));
    expect(requestBodies.last, containsPair('location', 'Karachi'));
    expect(find.text('Rs. 472,538.58'), findsOneWidget);
    expect(find.text('Retry prediction'), findsNothing);
  });

  testWidgets('animal cards show their saved model prediction', (tester) async {
    final animal = _animal();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ShortDetailAnimalCard(
            animal: animal,
            image: animal.mainImage,
            animalType: animal.animalType,
            breed: animal.breed,
            basePrice: animal.salePrice,
            gender: animal.gender,
            age: animal.age,
            weight: animal.weight,
            location: animal.city,
            status: animal.status,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI price: Rs. 185,000'), findsOneWidget);
    expect(find.text('AI health: Excellent'), findsOneWidget);
    expect(find.textContaining('Asking price'), findsOneWidget);
  });

  testWidgets('animal details show prediction and seller price separately', (
    tester,
  ) async {
    final animal = _animal().copyWith(status: 'pending');
    await tester.pumpWidget(
      MaterialApp(
        home: CattleDetailScreen(
          animal: animal,
          loadAnimal: (_) async => animal,
          loadCurrentUserId: () async => 'buyer-test',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Listing status: PENDING'), findsOneWidget);
    expect(find.text('AI Price Prediction'), findsOneWidget);
    expect(find.text('Predicted price: Rs. 185,000'), findsOneWidget);
    expect(find.text('Seller asking price: Rs. 200,000'), findsOneWidget);
    expect(find.text('Predicted health: Excellent'), findsOneWidget);
    expect(find.text('Seller-reported health'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Model probability: 79%'), findsOneWidget);
    expect(find.textContaining('veterinary examination'), findsOneWidget);
    expect(
      find.textContaining('Model: livestock-price-rf-1a75c66'),
      findsOneWidget,
    );
  });
}

AnimalModel _animal() => AnimalModel(
  id: 'animal-ai-1',
  ownerId: 'seller-ai-1',
  animalType: 'Cow',
  breed: 'Sahiwal',
  gender: 'Female',
  age: '3',
  color: 'Brown',
  weight: '400',
  health: 'Good',
  vaccinationStatus: '',
  vaccinationDetails: '',
  milk: '10',
  lactation: '',
  breedingInfo: '',
  saleType: 'fixed',
  startPrice: '',
  bidIncrement: '',
  auctionDuration: '',
  auctionStartDateTime: null,
  auctionEndDateTime: null,
  fixedPrice: '200000',
  city: 'Karachi',
  area: '',
  description: 'Healthy animal',
  mainImage: 'assets/cow/cow2.jpg',
  extraImages: const [],
  videoUrl: '',
  status: 'approved',
  aiPredictedPrice: 185000,
  aiModelVersion: 'livestock-price-rf-1a75c66',
  aiPredictionDate: DateTime.utc(2026, 11, 6),
  aiPredictedHealth: 'Excellent',
  aiHealthConfidence: 0.79,
  aiHealthModelVersion: 'livestock-health-rf-test',
  aiHealthPredictionDate: DateTime.utc(2026, 11, 6, 10),
);
