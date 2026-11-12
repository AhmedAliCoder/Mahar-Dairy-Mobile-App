import 'package:mahar_dairy_farm/data/services/api_client.dart';
import 'package:mahar_dairy_farm/orders/models/payment_model.dart';

class PaymentRepository {
  PaymentRepository._();
  static final PaymentRepository instance = PaymentRepository._();

  Future<PaymentQuote> getQuote(String animalId) async {
    final response = await ApiClient.get(
      'payments/quote?animalId=${Uri.encodeQueryComponent(animalId)}',
      authenticated: true,
    );
    final quote = response['quote'] as Map<String, dynamic>? ?? response;
    return PaymentQuote.fromJson(Map<String, dynamic>.from(quote));
  }

  Future<PaymentModel> createPayment({
    String? animalId,
    String? orderId,
    required String method,
    String shippingName = '',
    String shippingPhone = '',
    String shippingCity = '',
    String shippingAddress = '',
    String notes = '',
  }) async {
    final response = await ApiClient.post('payments/create', {
      if (animalId != null) 'animalId': animalId,
      if (orderId != null) 'orderId': orderId,
      'method': method,
      if (shippingName.isNotEmpty) 'shippingName': shippingName,
      if (shippingPhone.isNotEmpty) 'shippingPhone': shippingPhone,
      if (shippingCity.isNotEmpty) 'shippingCity': shippingCity,
      if (shippingAddress.isNotEmpty) 'shippingAddress': shippingAddress,
      if (notes.isNotEmpty) 'notes': notes,
    }, authenticated: true);
    return _payment(response);
  }

  Future<PaymentModel> simulateSuccess(String paymentId) async => _payment(
    await ApiClient.post(
      'payments/$paymentId/simulate-success',
      const {},
      authenticated: true,
    ),
  );

  Future<PaymentModel> simulateFailure(String paymentId) async => _payment(
    await ApiClient.post(
      'payments/$paymentId/simulate-failure',
      const {},
      authenticated: true,
    ),
  );

  Future<List<PaymentModel>> getMyPayments() async => _payments(
    await ApiClient.get('payments/my-payments', authenticated: true),
  );

  Future<List<PaymentModel>> getAdminPayments({
    String? status,
    String? method,
  }) async {
    final query = <String, String>{
      if (status != null && status != 'all') 'status': status,
      if (method != null && method != 'all') 'method': method,
    };
    final suffix = query.isEmpty ? '' : '?${Uri(queryParameters: query).query}';
    return _payments(
      await ApiClient.get('admin/payments$suffix', authenticated: true),
    );
  }

  Future<PaymentModel> markCodCollected(String paymentId) async => _payment(
    await ApiClient.patch(
      'admin/payments/$paymentId/cod-collected',
      const {},
      authenticated: true,
    ),
  );

  PaymentModel _payment(Map<String, dynamic> response) {
    final raw = response['payment'] as Map<String, dynamic>? ?? response;
    return PaymentModel.fromJson(Map<String, dynamic>.from(raw));
  }

  List<PaymentModel> _payments(Map<String, dynamic> response) {
    final raw = response['payments'] as List<dynamic>? ?? const [];
    return raw
        .map(
          (item) =>
              PaymentModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }
}
