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

  Future<OrderModel> createOrder({
    required String animalId,
    required String shippingName,
    required String shippingPhone,
    required String shippingCity,
    required String shippingAddress,
    String notes = '',
    String paymentMethod = 'cod',
  }) async {
    final response = await ApiClient.post(
      'orders',
      {
        'animalId': animalId,
        'shippingName': shippingName,
        'shippingPhone': shippingPhone,
        'shippingCity': shippingCity,
        'shippingAddress': shippingAddress,
        'notes': notes,
        'paymentMethod': paymentMethod,
      },
      authenticated: true,
    );
    final orderData = response['order'] as Map<String, dynamic>? ?? response;
    return OrderModel.fromJson(Map<String, dynamic>.from(orderData));
  }

  Future<OrderModel> settleAuction(
    String animalId, {
    String? expectedBidId,
  }) async {
    final response = await ApiClient.post(
      'orders/from-auction',
      {
        'animalId': animalId,
        if (expectedBidId != null) 'expectedBidId': expectedBidId,
      },
      authenticated: true,
    );
    final orderData = response['order'] as Map<String, dynamic>? ?? response;
    return OrderModel.fromJson(Map<String, dynamic>.from(orderData));
  }

  Future<OrderModel> updateOrderStatus(String id, String status) async {
    final response = await ApiClient.patch(
      'orders/$id/status',
      {'status': status},
      authenticated: true,
    );
    final orderData = response['order'] as Map<String, dynamic>? ?? response;
    return OrderModel.fromJson(Map<String, dynamic>.from(orderData));
  }
}
