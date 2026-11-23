import 'package:mahar_dairy_farm/data/services/api_client.dart';
import '../models/order_model.dart';

class OrderRepository {
  OrderRepository._();
  static final OrderRepository instance = OrderRepository._();

  Future<List<OrderModel>> getOrders({String? status}) async {
    final path =
        status != null && status.isNotEmpty && status != 'all'
            ? 'orders?status=$status'
            : 'orders';
    final response = await ApiClient.get(path, authenticated: true);
    final rawOrders = response['orders'] as List<dynamic>? ?? [];
    return rawOrders
        .map((item) => OrderModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<OrderModel> getOrder(String id) async {
    final response = await ApiClient.get('orders/$id', authenticated: true);
    final orderData = response['order'] as Map<String, dynamic>? ?? response;
    return OrderModel.fromJson(Map<String, dynamic>.from(orderData));
  }

  Future<OrderModel> settleAuction(
    String animalId, {
    String? expectedBidId,
  }) async {
    final response = await ApiClient.post('orders/from-auction', {
      'animalId': animalId,
      if (expectedBidId != null && expectedBidId.isNotEmpty)
        'expectedBidId': expectedBidId,
    }, authenticated: true);
    final orderData = response['order'] as Map<String, dynamic>? ?? response;
    return OrderModel.fromJson(Map<String, dynamic>.from(orderData));
  }

  Future<void> cancelOrder(String id) async {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Cannot be empty.');
    }
    await ApiClient.patch('orders/${Uri.encodeComponent(id)}/status', const {
      'status': 'cancelled',
    }, authenticated: true);
  }
}
