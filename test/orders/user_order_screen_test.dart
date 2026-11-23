import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/orders/models/order_model.dart';
import 'package:mahar_dairy_farm/user/screens/user_order_screen_widgets/user_order_screen.dart';

void main() {
  testWidgets(
    'auction wins show payment state and a buyer-only Pay Now action',
    (tester) async {
      const order = OrderModel(
        id: 'order-1',
        animalId: 'animal-1',
        buyerId: 'buyer-1',
        sellerId: 'seller-1',
        animalType: 'Cow',
        breed: 'Sahiwal',
        amount: 150000,
        status: 'pending',
        saleType: 'auction',
        paymentStatus: 'failed',
      );
      final loadStatuses = <String?>[];

      await tester.pumpWidget(
        MaterialApp(
          home: UserOrderScreen(
            currentUserId: 'buyer-1',
            loadOrders: ({status}) async {
              loadStatuses.add(status);
              return const [order];
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Payment Failed'), findsOneWidget);
      expect(find.text('Pay Now'), findsOneWidget);

      await tester.tap(find.text('My Winning Auctions'));
      await tester.pumpAndSettle();

      expect(find.text('Cow - Sahiwal'), findsOneWidget);
      expect(loadStatuses.last, isNull);
    },
  );

  testWidgets('seller does not see Pay Now on a pending seller order', (
    tester,
  ) async {
    const order = OrderModel(
      id: 'order-2',
      animalId: 'animal-2',
      buyerId: 'buyer-1',
      sellerId: 'seller-1',
      amount: 100000,
      status: 'pending',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: UserOrderScreen(
          currentUserId: 'seller-1',
          loadOrders: ({status}) async => const [order],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Awaiting Payment'), findsOneWidget);
    expect(find.text('Pay Now'), findsNothing);
  });
}
