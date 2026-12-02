import 'package:flutter/foundation.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';
import 'package:mahar_dairy_farm/utils/offline/offline_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/order_model.dart';

class OrderRepository {
  OrderRepository._();
  static final OrderRepository instance = OrderRepository._();

  Future<String?> _userScope() async {
    final preferences = await SharedPreferences.getInstance();
    final userId = preferences.getString('userId');
    return userId == null || userId.isEmpty ? null : userId;
  }

  Future<List<OrderModel>> getOrders({String? status}) async {
    final userId = await _userScope();
    final cacheKey = 'orders-$userId-${status ?? 'all'}';
    final path =
        status != null && status.isNotEmpty && status != 'all'
            ? 'orders?status=$status'
            : 'orders';
    try {
      final response = await ApiClient.get(path, authenticated: true);
      final rawOrders = response['orders'] as List<dynamic>? ?? [];
      final orders =
          rawOrders
              .map(
                (item) => OrderModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList();
      if (userId != null) {
        await _tryWriteCache(
          cacheKey,
          orders.map((order) => order.toJson()).toList(),
        );
      }
      return orders;
    } on ApiException catch (error) {
      if (!_isUnavailable(error) || userId == null) rethrow;
      final cached = await _readCache(cacheKey);
      if (cached is! List) rethrow;
      return cached
          .map((item) => OrderModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }
  }

  Future<OrderModel> getOrder(String id) async {
    final userId = await _userScope();
    final cacheKey = 'order-$userId-$id';
    try {
      final response = await ApiClient.get('orders/$id', authenticated: true);
      final orderData = response['order'] as Map<String, dynamic>? ?? response;
      final order = OrderModel.fromJson(Map<String, dynamic>.from(orderData));
      if (userId != null) await _tryWriteCache(cacheKey, order.toJson());
      return order;
    } on ApiException catch (error) {
      if (!_isUnavailable(error) || userId == null) rethrow;
      final cached = await _readCache(cacheKey);
      if (cached is! Map) rethrow;
      return OrderModel.fromJson(Map<String, dynamic>.from(cached));
    }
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

  bool _isUnavailable(ApiException error) =>
      error.statusCode == null || error.statusCode! >= 500;

  Future<Object?> _readCache(String key) async {
    try {
      return await OfflineStore.read(key);
    } catch (error) {
      if (kDebugMode) debugPrint('Could not read order cache: $error');
      return null;
    }
  }

  Future<void> _tryWriteCache(String key, Object? value) async {
    try {
      await OfflineStore.write(key, value);
    } catch (error) {
      if (kDebugMode) debugPrint('Could not save order cache: $error');
    }
  }
}
