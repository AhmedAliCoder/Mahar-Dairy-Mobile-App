import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';
import 'package:mahar_dairy_farm/animals/cattle_detail_screen.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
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
    final animal = _animal();
    await tester.pumpWidget(
      MaterialApp(
        home: CattleDetailScreen(
          animal: animal,
          loadAnimal: (_) async => animal,
        ),
      ),
    );
    await tester.pumpAndSettle();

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
