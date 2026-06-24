class ConversationModel {
  final String id;
  final String stationId;
  final String stationName;
  final String? stationLogo;
  final bool isVerified;
  final bool isOnline;
  final String lastMessage;
  final DateTime lastMessageTime;
  final int unreadCount;
  final bool isFavourite;
  final int remainingMessages;

  ConversationModel({
    required this.id,
    required this.stationId,
    required this.stationName,
    this.stationLogo,
    this.isVerified = false,
    this.isOnline = false,
    this.lastMessage = '',
    required this.lastMessageTime,
    this.unreadCount = 0,
    this.isFavourite = false,
    this.remainingMessages = 5,
  });

  ConversationModel copyWith({
    String? id,
    String? stationId,
    String? stationName,
    String? stationLogo,
    bool? isVerified,
    bool? isOnline,
    String? lastMessage,
    DateTime? lastMessageTime,
    int? unreadCount,
    bool? isFavourite,
    int? remainingMessages,
  }) {
    return ConversationModel(
      id: id ?? this.id,
      stationId: stationId ?? this.stationId,
      stationName: stationName ?? this.stationName,
      stationLogo: stationLogo ?? this.stationLogo,
      isVerified: isVerified ?? this.isVerified,
      isOnline: isOnline ?? this.isOnline,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      unreadCount: unreadCount ?? this.unreadCount,
      isFavourite: isFavourite ?? this.isFavourite,
      remainingMessages: remainingMessages ?? this.remainingMessages,
    );
  }

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      id: json['id'] ?? '',
      stationId: json['stationId'] ?? '',
      stationName: json['stationName'] ?? '',
      stationLogo: json['stationLogo'],
      isVerified: json['isVerified'] ?? false,
      isOnline: json['isOnline'] ?? false,
      lastMessage: json['lastMessage'] ?? '',
      lastMessageTime: json['lastMessageTime'] != null
          ? DateTime.parse(json['lastMessageTime'])
          : DateTime.now(),
      unreadCount: json['unreadCount'] ?? 0,
      isFavourite: json['isFavourite'] ?? false,
      remainingMessages: json['remainingMessages'] ?? 5,
    );
  }
}
