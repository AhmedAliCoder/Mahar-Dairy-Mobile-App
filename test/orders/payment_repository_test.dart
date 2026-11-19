import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';
import 'package:mahar_dairy_farm/orders/repositories/order_repository.dart';
import 'package:mahar_dairy_farm/orders/repositories/payment_repository.dart';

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

  test(
    'payment requests follow the animal/order and demo-simulation contract',
    () async {
      final sent = <http.Request>[];
      ApiClient.clientForTesting = MockClient((request) async {
        sent.add(request);
        if (request.url.path.endsWith('/payments/my-payments')) {
          return http.Response(
            jsonEncode({
              'payments': [
                {
                  'id': 'pay-1',
                  'method': 'jazzcash_demo',
                  'status': 'pending',
                  'amount': 10,
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/payments/pay-1/simulate-failure')) {
          return http.Response(
            jsonEncode({
              'payment': {
                'id': 'pay-1',
                'method': 'jazzcash_demo',
                'status': 'failed',
                'amount': 10,
              },
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/payments/pay-1/simulate-success')) {
          return http.Response(
            jsonEncode({
              'payment': {
                'id': 'pay-1',
                'method': 'jazzcash_demo',
                'status': 'paid',
                'amount': 10,
              },
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/payments/pay-1')) {
          return http.Response(
            jsonEncode({
              'payment': {
                'id': 'pay-1',
                'method': 'jazzcash_demo',
                'status': 'pending',
                'amount': 10,
              },
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/orders/from-auction')) {
          return http.Response(
            jsonEncode({
              'order': {
                'id': 'order-1',
                'animalId': 'animal-1',
                'amount': 10,
                'status': 'pending',
              },
            }),
            201,
          );
        }
        return http.Response(
          jsonEncode({
            'payment': {
              'id': 'pay-1',
              'method': 'jazzcash_demo',
              'status': 'pending',
              'amount': 10,
            },
          }),
          201,
        );
      });

      final repository = PaymentRepository.instance;
      final animalPayment = await repository.createForAnimal(
        animalId: 'animal-1',
        method: 'jazzcash_demo',
        shippingName: 'Buyer',
        shippingPhone: '03001234567',
        shippingCity: 'Lahore',
        shippingAddress: 'Farm road',
        notes: 'Call first',
      );
      final orderPayment = await repository.createForOrder(
        orderId: 'order-1',
        method: 'easypaisa_demo',
      );
      final payments = await repository.getMyPayments();
      final detail = await repository.getPayment('pay-1');
      final paid = await repository.simulateSuccess('pay-1');
      final order = await OrderRepository.instance.settleAuction(
        'animal-1',
        expectedBidId: 'bid-1',
      );

      expect(animalPayment.id, 'pay-1');
      expect(orderPayment.method, 'jazzcash_demo');
      expect(payments.single.amount, 10);
      expect(detail.status, 'pending');
      expect(paid.status, 'paid');
      expect(order.id, 'order-1');
      expect(sent[0].method, 'POST');
      expect(sent[0].url.path, '/api/payments/create');
      final animalBody = jsonDecode(sent[0].body) as Map<String, dynamic>;
      expect(animalBody['animalId'], 'animal-1');
      expect(animalBody.containsKey('orderId'), isFalse);
      expect(animalBody['method'], 'jazzcash_demo');
      expect(animalBody['shippingAddress'], 'Farm road');
      expect(sent[0].headers['authorization'], 'Bearer test-bearer');
      final orderBody = jsonDecode(sent[1].body) as Map<String, dynamic>;
      expect(orderBody, {'orderId': 'order-1', 'method': 'easypaisa_demo'});
      expect(sent[2].url.path, '/api/payments/my-payments');
      expect(sent[3].url.path, '/api/payments/pay-1');
      expect(sent[4].url.path, '/api/payments/pay-1/simulate-success');
      expect(sent[5].url.path, '/api/orders/from-auction');
      expect(jsonDecode(sent[5].body), {
        'animalId': 'animal-1',
        'expectedBidId': 'bid-1',
      });
    },
  );

  test('rejects invalid payment methods before sending a request', () async {
    ApiClient.clientForTesting = MockClient((_) async {
      fail('No request should be sent for an invalid payment method.');
    });
    await expectLater(
      PaymentRepository.instance.createForOrder(
        orderId: 'order-1',
        method: 'card',
      ),
      throwsArgumentError,
    );
  });
}
