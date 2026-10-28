import 'package:mahar_dairy_farm/data/services/api_client.dart';
import '../models/notification_model.dart';

class NotificationRepository {
  NotificationRepository._();
  static final NotificationRepository instance = NotificationRepository._();

  Future<List<NotificationModel>> getNotifications({
    int limit = 50,
    int offset = 0,
  }) async {
    final response = await ApiClient.get(
      'notifications?limit=$limit&offset=$offset',
      authenticated: true,
    );
    final rawList = response['notifications'] as List<dynamic>? ?? [];
    return rawList
        .map(
          (item) => NotificationModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<int> getUnreadCount() async {
    final response = await ApiClient.get(
      'notifications/unread-count',
      authenticated: true,
    );
    return (response['unreadCount'] as num?)?.toInt() ?? 0;
  }

  Future<void> markAsRead(String id) async {
    await ApiClient.patch(
      'notifications/$id/read',
      {},
      authenticated: true,
    );
  }

  Future<void> markAllAsRead() async {
    await ApiClient.patch(
      'notifications/read-all',
      {},
      authenticated: true,
    );
  }

  Future<void> deleteNotification(String id) async {
    await ApiClient.delete(
      'notifications/$id',
      authenticated: true,
    );
  }
}
