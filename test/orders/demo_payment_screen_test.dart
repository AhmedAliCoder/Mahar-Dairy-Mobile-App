import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/orders/models/payment_model.dart';
import 'package:mahar_dairy_farm/orders/screens/demo_payment_screen.dart';

void main() {
  testWidgets(
    'payment detail clearly labels demo and collects no credentials',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: DemoPaymentScreen(
            initialPayment: PaymentModel(
              id: 'payment-1',
              orderId: 'order-1',
              method: 'jazzcash_demo',
              status: 'pending',
              amount: 125000,
            ),
          ),
        ),
      );

      expect(find.text('DEMO PAYMENT'), findsOneWidget);
      expect(find.text('DEMO PAYMENT - NO REAL MONEY'), findsOneWidget);
      expect(
        find.textContaining('Never enter card or bank credentials'),
        findsOneWidget,
      );
      expect(find.text('Simulate successful DEMO PAYMENT'), findsOneWidget);
      expect(find.text('Simulate failed DEMO PAYMENT'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('PIN'), findsOneWidget);
      expect(find.textContaining('OTP'), findsOneWidget);
    },
  );

  testWidgets('successful payment displays its transaction receipt', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DemoPaymentScreen(
          initialPayment: PaymentModel(
            id: 'payment-2',
            orderId: 'order-2',
            transactionId: 'DEMO-123',
            method: 'jazzcash_demo',
            status: 'paid',
            amount: 125000,
          ),
        ),
      ),
    );

    expect(find.text('Transaction ID'), findsOneWidget);
    expect(find.text('Receipt ID'), findsOneWidget);
    expect(find.text('DEMO-123'), findsNWidgets(2));
    expect(
      find.textContaining(
        'The order is confirmed and the animal is marked sold',
      ),
      findsOneWidget,
    );
  });
}
