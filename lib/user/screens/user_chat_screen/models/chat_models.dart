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
  final int unreadCount;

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
    this.unreadCount = 0,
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
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'animalId': animalId,
    'animalType': animalType,
    'breed': breed,
    'animalImage': animalImage,
    'otherUserId': otherUserId,
    'otherName': otherName,
    'otherPicture': otherPicture,
    'lastMessage': lastMessage,
    'lastMessageAt': lastMessageAt?.toIso8601String(),
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
    'unreadCount': unreadCount,
  };
}

class ChatMessageModel {
  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final String senderName;
  final String senderRole;
  final DateTime? createdAt;
  final DateTime? readAt;
  final String clientMessageId;
  final ChatDeliveryStatus deliveryStatus;

  const ChatMessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    this.senderName = '',
    this.senderRole = '',
    this.createdAt,
    this.readAt,
    this.clientMessageId = '',
    this.deliveryStatus = ChatDeliveryStatus.sent,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['deliveryStatus']?.toString();
    return ChatMessageModel(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ?? '',
      senderId: json['senderId']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      senderName: json['senderName']?.toString() ?? '',
      senderRole: json['senderRole']?.toString() ?? '',
      clientMessageId: json['clientMessageId']?.toString() ?? '',
      deliveryStatus: ChatDeliveryStatus.values.firstWhere(
        (status) => status.name == rawStatus,
        orElse: () => ChatDeliveryStatus.sent,
      ),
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

  Map<String, dynamic> toJson() => {
    'id': id,
    'conversationId': conversationId,
    'senderId': senderId,
    'body': body,
    'senderName': senderName,
    'senderRole': senderRole,
    'clientMessageId': clientMessageId,
    'createdAt': createdAt?.toIso8601String(),
    'readAt': readAt?.toIso8601String(),
    'deliveryStatus': deliveryStatus.name,
  };

  ChatMessageModel copyWith({
    String? id,
    String? conversationId,
    String? senderId,
    String? body,
    String? senderName,
    String? senderRole,
    DateTime? createdAt,
    DateTime? readAt,
    String? clientMessageId,
    ChatDeliveryStatus? deliveryStatus,
  }) => ChatMessageModel(
    id: id ?? this.id,
    conversationId: conversationId ?? this.conversationId,
    senderId: senderId ?? this.senderId,
    body: body ?? this.body,
    senderName: senderName ?? this.senderName,
    senderRole: senderRole ?? this.senderRole,
    createdAt: createdAt ?? this.createdAt,
    readAt: readAt ?? this.readAt,
    clientMessageId: clientMessageId ?? this.clientMessageId,
    deliveryStatus: deliveryStatus ?? this.deliveryStatus,
  );
}

enum ChatDeliveryStatus { sent, pending, failed }
