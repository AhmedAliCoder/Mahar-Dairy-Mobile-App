import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/SplashScreen/splash.dart';
import 'package:mahar_dairy_farm/animals/widgets/animal_ai_prediction_panel.dart';
import 'package:mahar_dairy_farm/common/widgets/cards/dashboard_card.dart';
import 'package:mahar_dairy_farm/common/widgets/cards/quick_action_card.dart';
import 'package:mahar_dairy_farm/common/widgets/text/product_price_text.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

void main() {
  testWidgets(
    'responsive cards and price labels fit common Android screen sizes',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final views = [
        (physicalSize: const Size(320, 568), devicePixelRatio: 1.0),
        (physicalSize: const Size(720, 1600), devicePixelRatio: 2.0),
        (physicalSize: const Size(1236, 2745), devicePixelRatio: 3.0),
        (physicalSize: const Size(1600, 720), devicePixelRatio: 2.0),
      ];

      for (final view in views) {
        tester.view.physicalSize = view.physicalSize;
        tester.view.devicePixelRatio = view.devicePixelRatio;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder:
                  (context) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: const TextScaler.linear(1.25)),
                    child: Scaffold(
                      body: SingleChildScrollView(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AnimalBasePriceText(
                              label: 'Seller asking price:',
                              price: '1250000',
                            ),
                            const SizedBox(height: 8),
                            const AnimalAiPredictionPanel(
                              price: '875000',
                              health: 'Healthy',
                              status: 'ready',
                            ),
                            const SizedBox(height: 8),
                            QuickActionCard(
                              icon: Icons.settings,
                              title: 'Manage farm settings',
                              color: TColors.primaryColor,
                              positionIndex: 0,
                              onTap: () {},
                            ),
                            const SizedBox(height: 8),
                            const DashboardCard(
                              number: '1250000',
                              title: 'Pending animal approvals',
                              color: TColors.primaryColor,
                              icon: Icons.pets,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ),
          ),
        );

        expect(find.text('Seller asking price:'), findsOneWidget);
        expect(find.text('AI estimated price: Rs. 875000'), findsOneWidget);
        expect(find.text('Manage farm settings'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('splash screen scrolls instead of overflowing in compact views', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(640, 480);
    tester.view.devicePixelRatio = 2;

    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pump();

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
