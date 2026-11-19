import 'package:mahar_dairy_farm/data/services/api_client.dart';
import '../models/payment_model.dart';

class PaymentRepository {
  PaymentRepository._();
  static final PaymentRepository instance = PaymentRepository._();

  static const methods = <String>{'jazzcash_demo', 'easypaisa_demo', 'cod'};

  Future<PaymentModel> createForAnimal({
    required String animalId,
    required String method,
    required String shippingName,
    required String shippingPhone,
    required String shippingCity,
    required String shippingAddress,
    String notes = '',
  }) async {
    if (animalId.trim().isEmpty) {
      throw ArgumentError.value(animalId, 'animalId', 'Cannot be empty.');
    }
    _validateMethod(method);
    final response = await ApiClient.post('payments/create', {
      'animalId': animalId,
      'method': method,
      'shippingName': shippingName,
      'shippingPhone': shippingPhone,
      'shippingCity': shippingCity,
      'shippingAddress': shippingAddress,
      if (notes.trim().isNotEmpty) 'notes': notes.trim(),
    }, authenticated: true);
    return _parsePayment(response);
  }

  Future<PaymentModel> createForOrder({
    required String orderId,
    required String method,
  }) async {
    if (orderId.trim().isEmpty) {
      throw ArgumentError.value(orderId, 'orderId', 'Cannot be empty.');
    }
    _validateMethod(method);
    final response = await ApiClient.post('payments/create', {
      'orderId': orderId,
      'method': method,
    }, authenticated: true);
    return _parsePayment(response);
  }

  Future<List<PaymentModel>> getMyPayments() async {
    final response = await ApiClient.get(
      'payments/my-payments',
      authenticated: true,
    );
    final rawPayments = response['payments'] as List<dynamic>? ?? const [];
    return rawPayments
        .map((item) => PaymentModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<PaymentModel> getPayment(String id) async {
    final response = await ApiClient.get(
      'payments/${Uri.encodeComponent(id)}',
      authenticated: true,
    );
    return _parsePayment(response);
  }

  Future<PaymentModel> simulateSuccess(String id) =>
      _simulate(id, 'simulate-success');

  Future<PaymentModel> simulateFailure(String id) =>
      _simulate(id, 'simulate-failure');

  Future<PaymentModel> _simulate(String id, String action) async {
    final response = await ApiClient.post(
      'payments/${Uri.encodeComponent(id)}/$action',
      const {},
      authenticated: true,
    );
    return _parsePayment(response);
  }

  PaymentModel _parsePayment(Map<String, dynamic> response) {
    final raw = response['payment'] as Map<String, dynamic>? ?? response;
    return PaymentModel.fromJson(raw);
  }

  void _validateMethod(String method) {
    if (!methods.contains(method)) {
      throw ArgumentError.value(
        method,
        'method',
        'Unsupported payment method.',
      );
    }
  }
}
