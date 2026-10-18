import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';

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
}
