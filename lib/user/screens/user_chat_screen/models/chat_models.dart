class ConversationModel {
  final String id;
  final String animalId;
  final String animalType;
  final String breed;
  final String animalImage;
  final String otherUserId;
  final String otherName;
  final String otherPicture;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ConversationModel({
    required this.id,
    this.animalId = '',
    this.animalType = '',
    this.breed = '',
    this.animalImage = '',
    required this.otherUserId,
    required this.otherName,
    this.otherPicture = '',
    this.lastMessage = '',
    this.lastMessageAt,
    this.createdAt,
    this.updatedAt,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      id: json['id']?.toString() ?? '',
      animalId: json['animalId']?.toString() ?? '',
      animalType: json['animalType']?.toString() ?? '',
      breed: json['breed']?.toString() ?? '',
      animalImage: json['animalImage']?.toString() ?? '',
      otherUserId: json['otherUserId']?.toString() ?? '',
      otherName: json['otherName']?.toString() ?? 'User',
      otherPicture: json['otherPicture']?.toString() ?? '',
      lastMessage: json['lastMessage']?.toString() ?? '',
      lastMessageAt:
          json['lastMessageAt'] != null
              ? DateTime.tryParse(json['lastMessageAt'].toString())
              : null,
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
      updatedAt:
          json['updatedAt'] != null
              ? DateTime.tryParse(json['updatedAt'].toString())
              : null,
    );
  }
}

class ChatMessageModel {
  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final DateTime? createdAt;
  final DateTime? readAt;

  const ChatMessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    this.createdAt,
    this.readAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ?? '',
      senderId: json['senderId']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
      readAt:
          json['readAt'] != null
              ? DateTime.tryParse(json['readAt'].toString())
              : null,
    );
  }
}
