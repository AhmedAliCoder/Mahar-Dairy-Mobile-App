import 'package:mahar_dairy_farm/data/services/api_client.dart';
import '../models/chat_models.dart';

class ChatRepository {
  ChatRepository._();
  static final ChatRepository instance = ChatRepository._();

  Future<List<ConversationModel>> getConversations() async {
    final response = await ApiClient.get('chats', authenticated: true);
    final rawList = response['conversations'] as List<dynamic>? ?? [];
    return rawList
        .map(
          (item) => ConversationModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<ConversationModel> startConversation({
    String? userId,
    String? animalId,
  }) async {
    final body = <String, dynamic>{};
    if (userId != null && userId.isNotEmpty) body['userId'] = userId;
    if (animalId != null && animalId.isNotEmpty) body['animalId'] = animalId;

    final response = await ApiClient.post(
      'chats',
      body,
      authenticated: true,
    );
    final convData =
        response['conversation'] as Map<String, dynamic>? ?? response;
    return ConversationModel.fromJson(Map<String, dynamic>.from(convData));
  }

  Future<List<ChatMessageModel>> getMessages(String conversationId) async {
    final response = await ApiClient.get(
      'chats/$conversationId/messages',
      authenticated: true,
    );
    final rawList = response['messages'] as List<dynamic>? ?? [];
    return rawList
        .map(
          (item) => ChatMessageModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<ChatMessageModel> sendMessage(String conversationId, String body) async {
    final response = await ApiClient.post(
      'chats/$conversationId/messages',
      {'body': body},
      authenticated: true,
    );
    final msgData = response['message'] as Map<String, dynamic>? ?? response;
    return ChatMessageModel.fromJson(Map<String, dynamic>.from(msgData));
  }
}
