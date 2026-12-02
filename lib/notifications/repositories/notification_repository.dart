import 'package:flutter/foundation.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';
import 'package:mahar_dairy_farm/utils/offline/offline_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/notification_model.dart';

class NotificationRepository {
  NotificationRepository._();
  static final NotificationRepository instance = NotificationRepository._();

  Future<String?> _userScope() async {
    final preferences = await SharedPreferences.getInstance();
    final userId = preferences.getString('userId');
    return userId == null || userId.isEmpty ? null : userId;
  }

  Future<List<NotificationModel>> getNotifications({
    int limit = 50,
    int offset = 0,
  }) async {
    final userId = await _userScope();
    final key = 'notifications-$userId-$limit-$offset';
    try {
      final response = await ApiClient.get(
        'notifications?limit=$limit&offset=$offset',
        authenticated: true,
      );
      final rawList = response['notifications'] as List<dynamic>? ?? [];
      final notifications =
          rawList
              .map(
                (item) =>
                    NotificationModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList();
      if (userId != null) {
        await _tryWriteCache(
          key,
          notifications.map((item) => item.toJson()).toList(),
        );
      }
      return notifications;
    } on ApiException catch (error) {
      if (!_isUnavailable(error) || userId == null) rethrow;
      final cached = await _readCache(key);
      if (cached is! List) rethrow;
      return cached
          .map(
            (item) =>
                NotificationModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    }
  }

  Future<int> getUnreadCount() async {
    final userId = await _userScope();
    try {
      final response = await ApiClient.get(
        'notifications/unread-count',
        authenticated: true,
      );
      final unreadCount = (response['unreadCount'] as num?)?.toInt() ?? 0;
      if (userId != null) {
        await _tryWriteCache('notification-unread-$userId', unreadCount);
      }
      return unreadCount;
    } on ApiException catch (error) {
      if (!_isUnavailable(error) || userId == null) rethrow;
      final cached = await _readCache('notification-unread-$userId');
      if (cached is num) return cached.toInt();
      rethrow;
    }
  }

  Future<void> markAsRead(String id) async {
    await ApiClient.patch('notifications/$id/read', {}, authenticated: true);
    await _updateCachedNotifications((item) {
      if (item['id'] == id) item['isRead'] = true;
    });
  }

  Future<void> markAllAsRead() async {
    await ApiClient.patch('notifications/read-all', {}, authenticated: true);
    await _updateCachedNotifications((item) {
      item['isRead'] = true;
    });
  }

  Future<void> deleteNotification(String id) async {
    await ApiClient.delete('notifications/$id', authenticated: true);
    await _removeCachedNotification(id);
  }

  bool _isUnavailable(ApiException error) =>
      error.statusCode == null || error.statusCode! >= 500;

  Future<Object?> _readCache(String key) async {
    try {
      return await OfflineStore.read(key);
    } catch (error) {
      if (kDebugMode) debugPrint('Could not read notification cache: $error');
      return null;
    }
  }

  Future<void> _tryWriteCache(String key, Object? value) async {
    try {
      await OfflineStore.write(key, value);
    } catch (error) {
      if (kDebugMode) debugPrint('Could not save notification cache: $error');
    }
  }

  Future<void> _updateCachedNotifications(
    void Function(Map<String, dynamic>) update,
  ) async {
    final userId = await _userScope();
    if (userId == null) return;
    final key = 'notifications-$userId-50-0';
    final cached = await _readCache(key);
    if (cached is! List) return;
    final notifications =
        cached.map((item) => Map<String, dynamic>.from(item)).toList();
    for (final item in notifications) {
      update(item);
    }
    await _tryWriteCache(key, notifications);
  }

  Future<void> _removeCachedNotification(String id) async {
    final userId = await _userScope();
    if (userId == null) return;
    const keyLimit = 50;
    final key = 'notifications-$userId-$keyLimit-0';
    final cached = await _readCache(key);
    if (cached is! List) return;
    final notifications =
        cached
            .map((item) => Map<String, dynamic>.from(item))
            .where((item) => item['id'] != id)
            .toList();
    await _tryWriteCache(key, notifications);
  }
}
