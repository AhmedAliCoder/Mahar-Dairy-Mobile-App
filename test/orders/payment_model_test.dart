import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/orders/models/payment_model.dart';

void main() {
  test('payment quote parses server-calculated amounts and seller info', () {
    final quote = PaymentQuote.fromJson({
      'animalId': 'animal-1',
      'animalType': 'Cow',
      'breed': 'Sahiwal',
      'mainImage': '/uploads/cow.jpg',
      'sellerName': 'Seller Sam',
      'animalPrice': '145000.00',
      'commission': '0.00',
      'totalAmount': '145000.00',
    });

    expect(quote.sellerName, 'Seller Sam');
    expect(quote.animalPrice, 145000);
    expect(quote.commission, 0);
    expect(quote.totalAmount, 145000);
  });

  test('payment record retains demo reference and distinct payment status', () {
    final payment = PaymentModel.fromJson({
      'id': 'payment-1',
      'orderId': 'order-1',
      'transactionId': 'DEMO-123-ABC',
      'method': 'jazzcash_demo',
      'status': 'failed',
      'amount': '100.00',
      'commission': '0.00',
      'totalAmount': '100.00',
      'createdAt': '2026-11-12T10:00:00Z',
    });

    expect(payment.transactionId, startsWith('DEMO-'));
    expect(payment.status, 'failed');
    expect(payment.totalAmount, 100);
    expect(payment.createdAt, isNotNull);
  });
}
