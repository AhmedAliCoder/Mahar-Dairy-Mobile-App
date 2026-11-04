import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/animals/widgets/animal_ai_prediction_panel.dart';
import 'package:mahar_dairy_farm/common/widgets/text/product_price_text.dart';

void main() {
  testWidgets(
    'animal prices and AI prediction adapt to narrow and landscape layouts',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final size in [const Size(320, 568), const Size(800, 360)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimalBasePriceText(
                      label: 'Seller asking price:',
                      price: '1250000',
                    ),
                    SizedBox(height: 8),
                    AnimalAiPredictionPanel(
                      price: '875000',
                      health: 'Healthy',
                      status: 'ready',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(find.text('Seller asking price:'), findsOneWidget);
        expect(find.text('AI estimated price: Rs. 875000'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
