class NotificationModel {
  final String id;
  final String title;
  final String body;
  final String type;
  final String relatedEntityType;
  final String relatedEntityId;
  final bool isRead;
  final DateTime? createdAt;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    this.type = 'general',
    this.relatedEntityType = '',
    this.relatedEntityId = '',
    this.isRead = false,
    this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      type: json['type']?.toString() ?? 'general',
      relatedEntityType: json['relatedEntityType']?.toString() ?? '',
      relatedEntityId: json['relatedEntityId']?.toString() ?? '',
      isRead: json['isRead'] == true,
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'type': type,
      'relatedEntityType': relatedEntityType,
      'relatedEntityId': relatedEntityId,
      'isRead': isRead,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}
