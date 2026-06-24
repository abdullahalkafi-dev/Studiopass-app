class MessageModel {
  final String id;
  final String conversationId;
  final String senderId;
  final String? text;
  final String? imageUrl;
  final DateTime timestamp;
  final bool isRead;
  final bool isSentByMe;
  final String? showName;
  final String? senderName;

  MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    this.text,
    this.imageUrl,
    required this.timestamp,
    this.isRead = false,
    required this.isSentByMe,
    this.showName,
    this.senderName,
  });

  MessageModel copyWith({
    String? id,
    String? conversationId,
    String? senderId,
    String? text,
    String? imageUrl,
    DateTime? timestamp,
    bool? isRead,
    bool? isSentByMe,
    String? showName,
    String? senderName,
  }) {
    return MessageModel(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      text: text ?? this.text,
      imageUrl: imageUrl ?? this.imageUrl,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      isSentByMe: isSentByMe ?? this.isSentByMe,
      showName: showName ?? this.showName,
      senderName: senderName ?? this.senderName,
    );
  }

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id'] ?? json['_id'] ?? '',
      conversationId: json['conversationId'] ?? json['stationId'] ?? '',
      senderId: json['senderId'] ?? json['senderType'] ?? '',
      text: json['text'] ?? json['content'],
      imageUrl: json['imageUrl'],
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : (json['createdAt'] != null
              ? DateTime.parse(json['createdAt'])
              : DateTime.now()),
      isRead: json['isRead'] ?? json['isReplied'] ?? false,
      isSentByMe: json['isSentByMe'] ?? (json['senderType'] == 'user'),
      showName: json['showName'],
      senderName: json['senderName'],
    );
  }
}
