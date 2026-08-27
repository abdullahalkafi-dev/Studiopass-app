import 'package:studiopass/core/constants/api_endpoints.dart';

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

  static String _extractStationId(Map<String, dynamic> json) {
    final raw = json['conversationId'] ?? json['stationId'] ?? json['station'];
    if (raw == null) return '';
    if (raw is Map) {
      return raw['_id']?.toString() ?? raw['id']?.toString() ?? '';
    }
    return raw.toString();
  }

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    final rawImg = json['imageUrl'] ?? json['image'];
    final parsedImg = (rawImg != null && rawImg.toString().isNotEmpty)
        ? ApiEndpoints.minioImageUrl(rawImg.toString())
        : null;

    return MessageModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      conversationId: _extractStationId(json),
      senderId: (json['senderId'] ?? json['senderType'] ?? '').toString(),
      text: json['text'] ?? json['content'],
      imageUrl: parsedImg,
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now()
          : (json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
              : DateTime.now()),
      isRead: json['isRead'] ?? json['isReplied'] ?? false,
      isSentByMe: json['isSentByMe'] ?? (json['senderType'] == 'user'),
      showName: json['showName'],
      senderName: json['senderName'],
    );
  }
}
