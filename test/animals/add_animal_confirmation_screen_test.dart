import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/animals/add_animal_confirmation_screen.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';

void main() {
  testWidgets('review shows listing details and Back preserves the draft', (
    tester,
  ) async {
    final draftController = TextEditingController(text: 'Seller draft');
    var saveCalls = 0;
    bool? reviewResult;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (context) => Scaffold(
                body: Column(
                  children: [
                    TextField(controller: draftController),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(context)
                            .push<bool>(
                              MaterialPageRoute<bool>(
                                builder:
                                    (_) => AnimalListingConfirmationScreen(
                                      animal: _reviewAnimal(),
                                      mainImage: XFile.fromData(
                                        Uint8List(0),
                                        name: 'cow.jpg',
                                      ),
                                      extraImages: const [],
                                      video: null,
                                      onConfirm: () async {
                                        saveCalls++;
                                      },
                                    ),
                              ),
                            )
                            .then((value) => reviewResult = value);
                      },
                      child: const Text('Open review'),
                    ),
                  ],
                ),
              ),
        ),
      ),
    );

    await tester.tap(find.text('Open review'));
    await tester.pumpAndSettle();

    expect(find.text('Review Animal Listing'), findsOneWidget);
    expect(find.text('Cow'), findsOneWidget);
    expect(find.text('Sahiwal'), findsOneWidget);
    expect(find.text('PKR 125000'), findsOneWidget);
    expect(find.text('PKR 100000'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(reviewResult, isFalse);
    expect(draftController.text, 'Seller draft');
    expect(saveCalls, 0);
    draftController.dispose();
  });

  testWidgets('Confirm saves once and returns success', (tester) async {
    var saveCalls = 0;
    bool? reviewResult;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context)
                        .push<bool>(
                          MaterialPageRoute<bool>(
                            builder:
                                (_) => AnimalListingConfirmationScreen(
                                  animal: _reviewAnimal(),
                                  mainImage: XFile.fromData(
                                    Uint8List(0),
                                    name: 'cow.jpg',
                                  ),
                                  extraImages: const [],
                                  video: null,
                                  onConfirm: () async {
                                    saveCalls++;
                                  },
                                ),
                          ),
                        )
                        .then((value) => reviewResult = value);
                  },
                  child: const Text('Open review'),
                ),
              ),
        ),
      ),
    );

    await tester.tap(find.text('Open review'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(saveCalls, 1);
    expect(reviewResult, isTrue);
  });
}

AnimalModel _reviewAnimal() => AnimalModel.empty().copyWith(
  animalType: 'Cow',
  breed: 'Sahiwal',
  gender: 'Female',
  age: '4 years',
  color: 'Brown',
  weight: '370 kg',
  health: 'Good',
  saleType: 'auction',
  startPrice: '100000',
  auctionDuration: '7',
  city: 'Karachi',
  description: 'Healthy dairy cow',
  aiPredictedPrice: 125000,
);
