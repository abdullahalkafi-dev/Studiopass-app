class ConversationModel {
  final String id;
  final String stationId;
  final String stationName;
  final String? stationLogo;
  final bool isActive;
  final String lastMessage;
  final DateTime lastMessageTime;
  final int unreadCount;
  final bool isFavourite;
  final String? showName;
  final String? msisdn;

  ConversationModel({
    required this.id,
    required this.stationId,
    required this.stationName,
    this.stationLogo,
    this.isActive = false,
    this.lastMessage = '',
    required this.lastMessageTime,
    this.unreadCount = 0,
    this.isFavourite = false,
    this.showName,
    this.msisdn,
  });

  ConversationModel copyWith({
    String? id,
    String? stationId,
    String? stationName,
    String? stationLogo,
    bool? isActive,
    String? lastMessage,
    DateTime? lastMessageTime,
    int? unreadCount,
    bool? isFavourite,
    String? showName,
    String? msisdn,
  }) {
    return ConversationModel(
      id: id ?? this.id,
      stationId: stationId ?? this.stationId,
      stationName: stationName ?? this.stationName,
      stationLogo: stationLogo ?? this.stationLogo,
      isActive: isActive ?? this.isActive,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      unreadCount: unreadCount ?? this.unreadCount,
      isFavourite: isFavourite ?? this.isFavourite,
      showName: showName ?? this.showName,
      msisdn: msisdn ?? this.msisdn,
    );
  }

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      id: json['id'] ?? json['_id'] ?? '',
      stationId: json['stationId'] ?? json['station'] ?? json['_id'] ?? '',
      stationName: json['stationName'] ?? json['name'] ?? '',
      stationLogo: json['stationLogo'] ?? json['logo'],
      isActive: json['isActive'] ?? false,
      lastMessage: json['lastMessage'] ?? json['content'] ?? '',
      lastMessageTime: json['lastMessageTime'] != null
          ? DateTime.parse(json['lastMessageTime'])
          : (json['createdAt'] != null
              ? DateTime.parse(json['createdAt'])
              : DateTime.now()),
      // Replies from the station that the listener has not seen yet (not "my messages still waiting for an answer")
      unreadCount: json['unreadCount'] ?? 0,
      isFavourite: json['isFavourite'] ?? json['isFollowed'] ?? false,
      showName: json['showName'],
      msisdn: json['msisdn'],
    );
  }
}
