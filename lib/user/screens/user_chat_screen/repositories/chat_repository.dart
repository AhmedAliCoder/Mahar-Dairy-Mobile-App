import 'package:flutter/foundation.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/models/chat_models.dart';
import 'package:mahar_dairy_farm/utils/offline/offline_store.dart';
import 'package:mahar_dairy_farm/utils/network/connection_monitor.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class ChatRepository {
  ChatRepository._();
  static final ChatRepository instance = ChatRepository._();

  bool _isSyncing = false;

  Future<String> _userId() async {
    final preferences = await SharedPreferences.getInstance();
    final userId = preferences.getString('userId');
    if (userId == null || userId.isEmpty) {
      throw const ApiException('Sign in to use saved chat data.');
    }
    return userId;
  }

  String _conversationsKey(String userId) => 'chat-conversations-$userId';
  String _messagesKey(String userId, String conversationId) =>
      'chat-messages-$userId-$conversationId';
  String _outboxKey(String userId) => 'chat-outbox-$userId';

  Future<List<ConversationModel>> getConversations() async {
    final userId = await _userId();
    try {
      final response = await ApiClient.get('chats', authenticated: true);
      final rawList = response['conversations'] as List<dynamic>? ?? [];
      final conversations =
          rawList
              .map(
                (item) =>
                    ConversationModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList();
      await _tryWriteCache(
        _conversationsKey(userId),
        conversations.map((item) => item.toJson()).toList(),
      );
      return conversations;
    } on ApiException catch (error) {
      if (!_isUnavailable(error)) rethrow;
      final cached = await OfflineStore.read(_conversationsKey(userId));
      if (cached is! List) rethrow;
      return cached
          .map(
            (item) =>
                ConversationModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    }
  }

  Future<ConversationModel> startConversation({
    String? userId,
    String? animalId,
  }) async {
    final body = <String, dynamic>{};
    if (userId != null && userId.isNotEmpty) body['userId'] = userId;
    if (animalId != null && animalId.isNotEmpty) body['animalId'] = animalId;

    final response = await ApiClient.post('chats', body, authenticated: true);
    final convData =
        response['conversation'] as Map<String, dynamic>? ?? response;
    return ConversationModel.fromJson(Map<String, dynamic>.from(convData));
  }

  Future<List<ChatMessageModel>> getMessages(String conversationId) async {
    final userId = await _userId();
    List<ChatMessageModel> messages;
    try {
      final response = await ApiClient.get(
        'chats/$conversationId/messages',
        authenticated: true,
      );
      final rawList = response['messages'] as List<dynamic>? ?? [];
      messages =
          rawList
              .map(
                (item) =>
                    ChatMessageModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList();
      await _tryWriteCache(
        _messagesKey(userId, conversationId),
        messages.map((message) => message.toJson()).toList(),
      );
    } on ApiException catch (error) {
      if (!_isUnavailable(error)) rethrow;
      final cached = await OfflineStore.read(
        _messagesKey(userId, conversationId),
      );
      if (cached is! List) rethrow;
      messages =
          cached
              .map(
                (item) =>
                    ChatMessageModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList();
    }

    final pending = await _pendingMessages(userId, conversationId);
    return _mergeMessages(messages, pending);
  }

  Future<ChatMessageModel> sendMessage(
    String conversationId,
    String body,
  ) async {
    final userId = await _userId();
    final clientMessageId = const Uuid().v4();
    try {
      final response = await ApiClient.post(
        'chats/$conversationId/messages',
        {'body': body},
        authenticated: true,
        idempotencyKey: clientMessageId,
      );
      final msgData = response['message'] as Map<String, dynamic>? ?? response;
      final message = ChatMessageModel.fromJson(
        Map<String, dynamic>.from(msgData),
      );
      await _cacheConfirmedMessage(userId, message);
      return message;
    } on ApiException catch (error) {
      if (!_isUnavailable(error)) rethrow;
      final message = ChatMessageModel(
        id: 'local:$clientMessageId',
        conversationId: conversationId,
        senderId: userId,
        body: body,
        clientMessageId: clientMessageId,
        createdAt: DateTime.now(),
        deliveryStatus: ChatDeliveryStatus.pending,
      );
      await _enqueueMessage(userId, message);
      return message;
    }
  }

  Future<int> syncPendingMessages() async {
    if (_isSyncing) return _pendingCount();
    _isSyncing = true;
    try {
      final userId = await _userId();
      final queue = await _readOutbox(userId);
      for (final item in List<Map<String, dynamic>>.from(queue)) {
        final message = ChatMessageModel.fromJson(item);
        if (message.deliveryStatus == ChatDeliveryStatus.failed) continue;
        try {
          final response = await ApiClient.post(
            'chats/${Uri.encodeComponent(message.conversationId)}/messages',
            {'body': message.body},
            authenticated: true,
            idempotencyKey: message.clientMessageId,
          );
          final msgData =
              response['message'] as Map<String, dynamic>? ?? response;
          final confirmed = ChatMessageModel.fromJson(
            Map<String, dynamic>.from(msgData),
          );
          await _cacheConfirmedMessage(userId, confirmed);
          queue.removeWhere(
            (queued) => queued['clientMessageId'] == message.clientMessageId,
          );
          await _writeCache(_outboxKey(userId), queue);
        } on ApiException catch (error) {
          if (error.statusCode != null && error.statusCode! < 500) {
            final index = queue.indexWhere(
              (queued) => queued['clientMessageId'] == message.clientMessageId,
            );
            if (index >= 0) {
              queue[index] =
                  message
                      .copyWith(deliveryStatus: ChatDeliveryStatus.failed)
                      .toJson();
              await _writeCache(_outboxKey(userId), queue);
            }
          } else {
            break;
          }
        }
      }
      return queue.length;
    } finally {
      _isSyncing = false;
    }
  }

  Future<int> pendingMessageCount() async {
    final preferences = await SharedPreferences.getInstance();
    final userId = preferences.getString('userId');
    if (userId == null || userId.isEmpty) return 0;
    return (await _readOutbox(userId)).length;
  }

  Future<bool> hasFailedPendingMessages() async {
    final preferences = await SharedPreferences.getInstance();
    final userId = preferences.getString('userId');
    if (userId == null || userId.isEmpty) return false;
    final queue = await _readOutbox(userId);
    return queue.any(
      (item) => item['deliveryStatus'] == ChatDeliveryStatus.failed.name,
    );
  }

  Future<int> _pendingCount() async {
    final userId = await _userId();
    return (await _readOutbox(userId)).length;
  }

  Future<void> _enqueueMessage(String userId, ChatMessageModel message) async {
    final queue = await _readOutbox(userId);
    if (queue.any(
      (item) => item['clientMessageId'] == message.clientMessageId,
    )) {
      return;
    }
    queue.add(message.toJson());
    await _writeCache(_outboxKey(userId), queue);
    ConnectionMonitor.instance.setSyncStatus(
      status: SyncStatus.pending,
      pendingOperations: queue.length,
    );
  }

  Future<List<ChatMessageModel>> _pendingMessages(
    String userId,
    String conversationId,
  ) async {
    final queue = await _readOutbox(userId);
    return queue
        .where((item) => item['conversationId'] == conversationId)
        .map(ChatMessageModel.fromJson)
        .toList();
  }

  Future<List<Map<String, dynamic>>> _readOutbox(String userId) async {
    final raw = await OfflineStore.read(_outboxKey(userId));
    if (raw == null) return [];
    if (raw is! List) {
      throw const FormatException('Saved chat outbox data is invalid.');
    }
    return raw.map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<void> _cacheConfirmedMessage(
    String userId,
    ChatMessageModel message,
  ) async {
    final key = _messagesKey(userId, message.conversationId);
    var existing = <ChatMessageModel>[];
    try {
      final raw = await OfflineStore.read(key);
      if (raw is List) {
        existing =
            raw
                .map(
                  (item) => ChatMessageModel.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList();
      }
    } catch (error) {
      if (kDebugMode) debugPrint('Could not read chat message cache: $error');
    }
    final merged = _mergeMessages(existing, [message]);
    await _tryWriteCache(key, merged.map((item) => item.toJson()).toList());
  }

  List<ChatMessageModel> _mergeMessages(
    List<ChatMessageModel> first,
    List<ChatMessageModel> second,
  ) {
    final messages = <String, ChatMessageModel>{};
    for (final message in [...first, ...second]) {
      final key =
          message.clientMessageId.isNotEmpty
              ? message.clientMessageId
              : message.id;
      final previous = messages[key];
      if (previous == null ||
          message.deliveryStatus == ChatDeliveryStatus.sent) {
        messages[key] = message;
      }
    }
    final merged =
        messages.values.toList()..sort((left, right) {
          final leftAt =
              left.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final rightAt =
              right.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return leftAt.compareTo(rightAt);
        });
    return merged;
  }

  Future<void> _writeCache(String key, Object? value) async {
    await OfflineStore.write(key, value);
  }

  Future<void> _tryWriteCache(String key, Object? value) async {
    try {
      await _writeCache(key, value);
    } catch (error) {
      if (kDebugMode) debugPrint('Could not save local chat cache: $error');
    }
  }

  bool _isUnavailable(ApiException error) =>
      error.statusCode == null || error.statusCode! >= 500;
}
