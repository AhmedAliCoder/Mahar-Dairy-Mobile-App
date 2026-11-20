import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/animals/controllers/animal_controller.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';

void main() {
  testWidgets('prevents duplicate animal submissions while saving', (
    tester,
  ) async {
    final completer = Completer<AnimalCreationResult>();
    var saveCount = 0;
    final controller = AddAnimalController(
      saveAnimal: ({required animal, mainImage, extraImages, video}) {
        saveCount++;
        return completer.future;
      },
    );
    await tester.pumpWidget(
      MaterialApp(home: Form(key: controller.formKey, child: const SizedBox())),
    );
    controller.mainImage = XFile('cow.jpg');
    controller.auctionDuration.text = '7';

    final firstSubmission = controller.addAnimal();
    expect(controller.isLoading, isTrue);
    expect(await controller.addAnimal(), isFalse);
    expect(saveCount, 1);

    completer.complete(
      const AnimalCreationResult(
        animalId: 'animal-123',
        message: 'Listing submitted for Owner approval.',
      ),
    );
    expect(await firstSubmission, isTrue);
    expect(controller.isLoading, isFalse);
    expect(controller.successMessage, 'Listing submitted for Owner approval.');
    controller.dispose();
  });

  testWidgets('clears loading state and propagates create errors', (
    tester,
  ) async {
    final controller = AddAnimalController(
      saveAnimal: ({required animal, mainImage, extraImages, video}) async {
        throw Exception('Listing could not be saved.');
      },
    );
    await tester.pumpWidget(
      MaterialApp(home: Form(key: controller.formKey, child: const SizedBox())),
    );
    controller.mainImage = XFile('cow.jpg');
    controller.auctionDuration.text = '7';

    final submission = controller.addAnimal();
    expect(controller.isLoading, isTrue);
    await expectLater(submission, throwsA(isA<Exception>()));
    expect(controller.isLoading, isFalse);
    controller.dispose();
  });

  test('validates auction duration against the API range', () {
    expect(AddAnimalController.validateAuctionDuration('1'), isNull);
    expect(AddAnimalController.validateAuctionDuration('90'), isNull);
    expect(
      AddAnimalController.validateAuctionDuration('0'),
      'Enter a duration from 1 to 90 days',
    );
    expect(
      AddAnimalController.validateAuctionDuration('91'),
      'Enter a duration from 1 to 90 days',
    );
    expect(
      AddAnimalController.validateAuctionDuration('7.5'),
      'Enter a duration from 1 to 90 days',
    );
    expect(
      AddAnimalController.validateAuctionDuration(''),
      'Enter a duration from 1 to 90 days',
    );
  });

  testWidgets('does not submit an auction outside the allowed duration', (
    tester,
  ) async {
    var saveCount = 0;
    final controller = AddAnimalController(
      saveAnimal: ({required animal, mainImage, extraImages, video}) async {
        saveCount++;
        return const AnimalCreationResult(
          animalId: 'animal-123',
          message: 'Listing submitted for Owner approval.',
        );
      },
    );
    await tester.pumpWidget(
      MaterialApp(home: Form(key: controller.formKey, child: const SizedBox())),
    );
    controller.mainImage = XFile('cow.jpg');
    controller.auctionDuration.text = '91';

    expect(await controller.addAnimal(), isFalse);
    expect(saveCount, 0);
    expect(controller.isLoading, isFalse);
    controller.dispose();
  });

  testWidgets('passes current model predictions into the saved animal', (
    tester,
  ) async {
    AnimalModel? savedAnimal;
    final controller = AddAnimalController(
      saveAnimal: ({required animal, mainImage, extraImages, video}) async {
        savedAnimal = animal;
        return const AnimalCreationResult(
          animalId: 'animal-123',
          message: 'Listing submitted for Owner approval.',
        );
      },
    );
    await tester.pumpWidget(
      MaterialApp(home: Form(key: controller.formKey, child: const SizedBox())),
    );
    controller.mainImage = XFile('cow.jpg');
    controller.auctionDuration.text = '7';

    await controller.addAnimal(
      pricePrediction: AnimalPricePrediction(
        predictedPrice: 472538.58,
        modelVersion: 'livestock-price-rf-1a75c66',
        predictionDate: DateTime.utc(2026, 11, 20),
      ),
      healthPrediction: AnimalHealthPrediction(
        predictedHealth: 'Good',
        modelVersion: 'livestock-health-rf-test',
        predictionDate: DateTime.utc(2026, 11, 20),
        confidence: 0.82,
      ),
    );

    expect(savedAnimal?.aiPredictedPrice, 472538.58);
    expect(savedAnimal?.aiModelVersion, 'livestock-price-rf-1a75c66');
    expect(savedAnimal?.aiPredictionDate, DateTime.utc(2026, 11, 20));
    expect(savedAnimal?.aiPredictedHealth, 'Good');
    expect(savedAnimal?.aiHealthConfidence, 0.82);
    controller.dispose();
  });
}
