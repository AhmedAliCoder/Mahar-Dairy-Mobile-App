import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/shortdetail_animal_card.dart';
import 'package:mahar_dairy_farm/animals/widgets/product_meta_data.dart';

void main() {
  testWidgets('required form fields show errors before an animal can submit', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AddAnimalScreen()));

    final submitButton = find.widgetWithText(ElevatedButton, 'Add Animal');
    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Please select animal type'), findsOneWidget);
    expect(find.text('Breed required'), findsOneWidget);
    expect(find.text('Please upload main image'), findsNothing);
  });

  testWidgets('auction increment rules are visible and not editable', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AddAnimalScreen()));

    final note = find.text('Note: Automatic Auction Increment');
    await tester.ensureVisible(note);
    await tester.pumpAndSettle();

    expect(note, findsOneWidget);
    expect(find.text('PKR 0–49,999: PKR 2,000 increment.'), findsOneWidget);
    expect(find.text('Bid Increment'), findsNothing);
  });

  testWidgets('milk field is hidden for male animals and visible for females', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AddAnimalScreen()));

    expect(find.text('Milk Information'), findsNothing);

    final radioTiles = find.byType(RadioListTile<String>);
    expect(radioTiles, findsNWidgets(2));

    final maleRadio = tester.widget<RadioListTile<String>>(radioTiles.at(0));
    final femaleRadio = tester.widget<RadioListTile<String>>(radioTiles.at(1));

    maleRadio.onChanged?.call('Male');
    await tester.pumpAndSettle();
    expect(find.text('Milk Information'), findsNothing);

    femaleRadio.onChanged?.call('Female');
    await tester.pumpAndSettle();
    expect(find.text('Milk Information'), findsOneWidget);
    expect(find.text('Milk / Day'), findsOneWidget);
  });

  testWidgets('male short details hide milk and display calf details', (
    tester,
  ) async {
    const animal = AnimalModel(
      id: 'animal-1',
      ownerId: '',
      animalType: 'Cow',
      breed: 'Sahiwal',
      gender: 'Male',
      age: '3 years',
      color: 'Brown',
      weight: '400 kg',
      health: 'Good',
      milk: '10 litres',
      calves: [
        AnimalCalf(
          gender: 'Female',
          color: 'Brown',
          age: '6 months',
          weight: '80 kg',
          health: 'Good',
        ),
      ],
      saleType: 'auction',
      startPrice: '250000',
      bidIncrement: '',
      auctionDuration: '7',
      auctionStartDateTime: null,
      auctionEndDateTime: null,
      fixedPrice: '',
      city: 'Nawabshah',
      area: '',
      description: '',
      mainImage: '',
      extraImages: [],
      videoUrl: '',
      status: 'pending',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ShortDetailAnimalCard(
              animal: animal,
              animalType: 'Cow',
              breed: 'Sahiwal',
              gender: 'Male',
              age: '3 years',
              weight: '400 kg',
              milk: '10 litres',
              basePrice: '250000',
              status: 'pending',
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('Milk :'), findsNothing);
    expect(
      find.text(
        'Calf 1: Female, Color Brown, Age 6 months, Weight 80 kg, Health Good',
      ),
      findsOneWidget,
    );
  });

  testWidgets('male full details omit milk and show calf details', (
    tester,
  ) async {
    final animal = AnimalModel.empty().copyWith(
      gender: 'Male',
      calves: const [
        AnimalCalf(
          gender: 'Male',
          color: 'Black',
          age: '4 months',
          weight: '60 kg',
          health: 'Good',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: TProductMetaData(animal: animal)),
        ),
      ),
    );

    expect(find.text('Milk'), findsNothing);
    expect(find.text('Calf details'), findsOneWidget);
    expect(
      find.text(
        'Calf 1: Male, Color Black, Age 4 months, Weight 60 kg, Health Good',
      ),
      findsOneWidget,
    );
  });
}
