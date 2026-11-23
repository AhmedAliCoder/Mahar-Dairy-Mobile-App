import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';
import 'package:mahar_dairy_farm/orders/models/payment_model.dart';
import 'package:mahar_dairy_farm/orders/screens/demo_payment_screen.dart';
import 'package:mahar_dairy_farm/orders/screens/payment_history_screen.dart';

void main() {
  late http.Client originalClient;
  late Future<String?> Function() originalTokenReader;

  setUp(() {
    originalClient = ApiClient.clientForTesting;
    originalTokenReader = ApiClient.tokenReaderForTesting;
    ApiClient.tokenReaderForTesting = () async => 'test-bearer';
  });

  tearDown(() {
    ApiClient.clientForTesting.close();
    ApiClient.clientForTesting = originalClient;
    ApiClient.tokenReaderForTesting = originalTokenReader;
  });

  testWidgets(
    'pending payment has one confirm button and confirms successfully',
    (tester) async {
      final requests = <http.Request>[];
      final response = Completer<http.Response>();
      ApiClient.clientForTesting = MockClient((request) async {
        requests.add(request);
        return response.future;
      });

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

      expect(find.text('PRACTICE PAYMENT - NO REAL MONEY'), findsOneWidget);
      expect(find.text('Confirm Payment'), findsOneWidget);
      expect(find.bySubtype<ElevatedButton>(), findsOneWidget);
      expect(
        find.textContaining('Never enter card or bank credentials'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.text('Confirm Payment'));
      await tester.pump();

      final confirmButton = tester.widget<ElevatedButton>(
        find.bySubtype<ElevatedButton>(),
      );
      expect(confirmButton.onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Confirm Payment'), warnIfMissed: false);
      expect(requests, hasLength(1));

      response.complete(
        http.Response(
          jsonEncode({
            'payment': {
              'id': 'payment-1',
              'orderId': 'order-1',
              'transactionId': 'DEMO-123',
              'method': 'jazzcash_demo',
              'status': 'paid',
              'amount': 125000,
            },
          }),
          200,
        ),
      );
      await tester.pumpAndSettle();

      expect(requests, hasLength(1));
      expect(
        requests.single.url.path,
        '/api/payments/payment-1/simulate-success',
      );
      expect(find.textContaining('Payment Successful'), findsOneWidget);
      expect(find.text('Receipt ID'), findsOneWidget);
      expect(find.text('DEMO-123'), findsNWidgets(2));
      expect(find.text('Confirm Payment'), findsNothing);
    },
  );

  testWidgets('confirming an order creates and completes a demo payment once', (
    tester,
  ) async {
    final requests = <http.Request>[];
    ApiClient.clientForTesting = MockClient((request) async {
      requests.add(request);
      final payment =
          request.url.path.endsWith('/payments/create')
              ? {
                'id': 'payment-2',
                'orderId': 'order-2',
                'transactionId': 'DEMO-456',
                'method': 'jazzcash_demo',
                'status': 'pending',
                'amount': 150000,
              }
              : {
                'id': 'payment-2',
                'orderId': 'order-2',
                'transactionId': 'DEMO-456',
                'method': 'jazzcash_demo',
                'status': 'paid',
                'amount': 150000,
              };
      return http.Response(jsonEncode({'payment': payment}), 200);
    });

    await tester.pumpWidget(
      const MaterialApp(home: DemoPaymentScreen(orderId: 'order-2')),
    );
    expect(find.text('Confirm Payment'), findsOneWidget);
    expect(find.bySubtype<ElevatedButton>(), findsOneWidget);

    await tester.tap(find.text('Confirm Payment'));
    await tester.pumpAndSettle();

    expect(requests, hasLength(2));
    expect(requests[0].url.path, '/api/payments/create');
    expect(jsonDecode(requests[0].body), {
      'orderId': 'order-2',
      'method': 'jazzcash_demo',
    });
    expect(requests[1].url.path, '/api/payments/payment-2/simulate-success');
    expect(find.textContaining('Payment Successful'), findsOneWidget);
  });

  testWidgets('canceling pending demo payment cancels the order', (
    tester,
  ) async {
    final requests = <http.Request>[];
    ApiClient.clientForTesting = MockClient((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode({
          'order': {'id': 'order-3', 'status': 'cancelled'},
        }),
        200,
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (context) => Scaffold(
                body: TextButton(
                  onPressed:
                      () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder:
                              (_) => const DemoPaymentScreen(
                                initialPayment: PaymentModel(
                                  id: 'payment-3',
                                  orderId: 'order-3',
                                  method: 'jazzcash_demo',
                                  status: 'pending',
                                ),
                              ),
                        ),
                      ),
                  child: const Text('Open payment'),
                ),
              ),
        ),
      ),
    );
    await tester.tap(find.text('Open payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(requests, hasLength(1));
    expect(requests.single.method, 'PATCH');
    expect(requests.single.url.path, '/api/orders/order-3/status');
    expect(jsonDecode(requests.single.body), {'status': 'cancelled'});
    expect(find.text('Open payment'), findsOneWidget);
  });

  testWidgets('paid payment shows its demo receipt without another action', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DemoPaymentScreen(
          initialPayment: PaymentModel(
            id: 'payment-4',
            orderId: 'order-4',
            transactionId: 'DEMO-789',
            method: 'jazzcash_demo',
            status: 'paid',
            amount: 125000,
          ),
        ),
      ),
    );

    expect(find.text('Receipt ID'), findsOneWidget);
    expect(find.text('DEMO-789'), findsNWidgets(2));
    expect(
      find.textContaining('The order is paid and the animal is marked sold'),
      findsOneWidget,
    );
    expect(find.text('Confirm Payment'), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('payment history shows user-facing method labels', (
    tester,
  ) async {
    ApiClient.clientForTesting = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'payments': [
            {
              'id': 'payment-5',
              'orderId': 'order-5',
              'method': 'jazzcash_demo',
              'status': 'pending',
              'amount': 2500,
            },
          ],
        }),
        200,
      );
    });

    await tester.pumpWidget(const MaterialApp(home: PaymentHistoryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Payment History'), findsOneWidget);
    expect(find.textContaining('Mobile Wallet (Practice)'), findsOneWidget);
    expect(find.textContaining('jazzcash_demo'), findsNothing);
  });
}
