class SupportConversation {
  final String id;
  final String ticketId;
  final String userId;
  final String? countryId;
  final String? assignedAgentId;
  final String status; // OPEN, ASSIGNED, CLOSED
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final DateTime? createdAt;

  SupportConversation({
    required this.id,
    required this.ticketId,
    required this.userId,
    this.countryId,
    this.assignedAgentId,
    required this.status,
    this.lastMessage,
    this.lastMessageAt,
    this.createdAt,
  });

  factory SupportConversation.fromJson(Map<String, dynamic> json) {
    return SupportConversation(
      id: json['_id'] ?? json['id'] ?? '',
      ticketId: json['ticketId'] ?? '',
      userId: json['userId'] is Map ? json['userId']['_id'] ?? '' : (json['userId'] ?? ''),
      countryId: json['countryId'] is Map ? json['countryId']['_id'] : json['countryId'],
      assignedAgentId: json['assignedAgentId'] is Map ? json['assignedAgentId']['_id'] : json['assignedAgentId'],
      status: json['status'] ?? 'OPEN',
      lastMessage: json['lastMessage'],
      lastMessageAt: json['lastMessageAt'] != null ? DateTime.tryParse(json['lastMessageAt']) : null,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
    );
  }
}

class SupportMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderRole; // user, customer_care, super_admin
  final String? senderName;
  final String message;
  final List<String> attachments;
  final DateTime? createdAt;

  SupportMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderRole,
    this.senderName,
    required this.message,
    this.attachments = const [],
    this.createdAt,
  });

  factory SupportMessage.fromJson(Map<String, dynamic> json) {
    return SupportMessage(
      id: json['_id'] ?? json['id'] ?? '',
      conversationId: json['conversationId'] ?? '',
      senderId: json['senderId'] is Map ? json['senderId']['_id'] ?? '' : (json['senderId'] ?? ''),
      senderRole: json['senderRole'] ?? 'user',
      senderName: json['senderName'],
      message: json['message'] ?? '',
      attachments: json['attachments'] != null ? List<String>.from(json['attachments']) : [],
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
    );
  }
}
