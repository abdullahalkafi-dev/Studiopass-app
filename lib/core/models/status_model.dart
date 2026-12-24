class StatusModel {
  final String id;
  final String stationId;
  final String? createdBy;
  final String type;
  final String content;
  final String? media;
  final String? mediaType;
  final String? thumbnail;
  final String? stickerUrl;
  final StatusTopFan? topFan;
  final String? weekStart;
  final String? weekEnd;
  final DateTime expiresAt;
  final int viewCount;
  int likeCount;
  bool isLiked;
  bool isViewed;
  final DateTime createdAt;

  StatusModel({
    required this.id,
    required this.stationId,
    this.createdBy,
    required this.type,
    required this.content,
    this.media,
    this.mediaType,
    this.thumbnail,
    this.stickerUrl,
    this.topFan,
    this.weekStart,
    this.weekEnd,
    required this.expiresAt,
    this.viewCount = 0,
    this.likeCount = 0,
    this.isLiked = false,
    this.isViewed = false,
    required this.createdAt,
  });

  bool get isActive => DateTime.now().isBefore(expiresAt);

  /// Posted by the station's staff. Automatic posts (weekly top fans) have nobody to answer a reply.
  bool get acceptsReplies => type == 'manual';
  bool get hasMedia => media != null && media!.isNotEmpty;
  bool get isVideo => mediaType == 'video' || (media != null && media!.toLowerCase().contains('.mp4'));

  StatusModel copyWith({
    String? id,
    String? stationId,
    String? createdBy,
    String? type,
    String? content,
    String? media,
    String? mediaType,
    String? thumbnail,
    StatusTopFan? topFan,
    String? weekStart,
    String? weekEnd,
    DateTime? expiresAt,
    int? viewCount,
    int? likeCount,
    bool? isLiked,
    bool? isViewed,
    DateTime? createdAt,
  }) {
    return StatusModel(
      id: id ?? this.id,
      stationId: stationId ?? this.stationId,
      createdBy: createdBy ?? this.createdBy,
      type: type ?? this.type,
      content: content ?? this.content,
      media: media ?? this.media,
      mediaType: mediaType ?? this.mediaType,
      thumbnail: thumbnail ?? this.thumbnail,
      topFan: topFan ?? this.topFan,
      weekStart: weekStart ?? this.weekStart,
      weekEnd: weekEnd ?? this.weekEnd,
      expiresAt: expiresAt ?? this.expiresAt,
      viewCount: viewCount ?? this.viewCount,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      isViewed: isViewed ?? this.isViewed,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory StatusModel.fromJson(Map<String, dynamic> json) {
    return StatusModel(
      id: json['_id'] ?? json['id'] ?? '',
      stationId: json['station'] is Map
          ? json['station']['_id'] ?? ''
          : json['station'] ?? '',
      createdBy: json['createdBy'] is Map
          ? json['createdBy']['_id']
          : json['createdBy'],
      type: json['type'] ?? 'manual',
      content: json['content'] ?? '',
      media: json['media'],
      mediaType: json['mediaType'],
      thumbnail: json['thumbnail'],
      stickerUrl: json['stickerUrl'],
      topFan: json['topFan'] != null && (json['topFan'] as Map).isNotEmpty
          ? StatusTopFan.fromJson(json['topFan'])
          : null,
      weekStart: json['weekStart'],
      weekEnd: json['weekEnd'],
      expiresAt: DateTime.tryParse(json['expiresAt'] ?? '') ?? DateTime.now(),
      viewCount: json['viewCount'] ?? 0,
      likeCount: json['likeCount'] ?? 0,
      isLiked: json['isLiked'] ?? false,
      isViewed: json['isViewed'] ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}

/// A station whose updates the listener muted.
class MutedStation {
  final StationInfo station;

  const MutedStation(this.station);

  factory MutedStation.fromJson(Map<String, dynamic> json) {
    final station = json['station'];
    return MutedStation(StationInfo.fromJson(station is Map ? Map<String, dynamic>.from(station) : const {}));
  }
}

/// What the reply box tells the listener before anything is sent or charged.
class StatusReplyInfo {
  final bool canReply;

  /// Radio / TV with no show on air: nothing can be sent until [nextShowStartsAt]
  final bool isOffAir;
  final int cost;

  /// The show on air that will get the reply (null for channels)
  final String? showName;
  final String? nextShowName;
  final DateTime? nextShowStartsAt;

  const StatusReplyInfo({
    required this.canReply,
    this.isOffAir = false,
    this.cost = 1,
    this.showName,
    this.nextShowName,
    this.nextShowStartsAt,
  });

  factory StatusReplyInfo.fromJson(Map<String, dynamic> json) {
    final show = json['show'];
    final next = json['nextShow'];
    final cost = json['cost'];
    return StatusReplyInfo(
      canReply: json['canReply'] == true,
      isOffAir: json['reason'] == 'off_air',
      cost: cost is num ? cost.toInt() : 1,
      showName: show is Map ? show['name']?.toString() : null,
      nextShowName: next is Map ? next['name']?.toString() : null,
      nextShowStartsAt: next is Map ? DateTime.tryParse(next['startsAt']?.toString() ?? '') : null,
    );
  }
}

class StatusTopFan {
  final String userId;
  final String name;
  final int creditsUsed;
  final int rank;

  StatusTopFan({
    required this.userId,
    required this.name,
    required this.creditsUsed,
    required this.rank,
  });

  factory StatusTopFan.fromJson(Map<String, dynamic> json) {
    return StatusTopFan(
      userId: json['user'] is Map ? json['user']['_id'] ?? '' : json['user'] ?? '',
      name: json['name'] ?? 'Unknown',
      creditsUsed: json['creditsUsed'] ?? 0,
      rank: json['rank'] ?? 0,
    );
  }
}

class StationWithStatuses {
  final StationInfo station;
  final List<StatusModel> statuses;

  StationWithStatuses({
    required this.station,
    required this.statuses,
  });

  factory StationWithStatuses.fromJson(Map<String, dynamic> json) {
    // Station info comes flattened from aggregation: stationName, stationLogo, stationisActive
    // Or from nested station object
    final stationInfo = StationInfo(
      id: json['station'] is Map ? json['station']['_id'] ?? '' : json['station'] ?? '',
      name: json['stationName'] ?? (json['station'] is Map ? json['station']['name'] ?? '' : ''),
      logo: json['stationLogo'] ?? (json['station'] is Map ? json['station']['logo'] : null),
      isActive: json['stationIsActive'] ?? (json['station'] is Map ? json['station']['isActive'] ?? false : false),
    );

    final statusesList = json['statuses'] as List<dynamic>? ?? [];

    return StationWithStatuses(
      station: stationInfo,
      statuses: statusesList
          .map((s) => StatusModel.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  StatusModel? get latestStatus => statuses.isNotEmpty ? statuses.last : null;
  bool get hasUnviewed => statuses.any((s) => !s.isViewed);
  bool get allViewed => statuses.isNotEmpty && statuses.every((s) => s.isViewed);
}

class StationInfo {
  final String id;
  final String name;
  final String? logo;
  final bool isActive;

  StationInfo({
    required this.id,
    required this.name,
    this.logo,
    this.isActive = false,
  });

  factory StationInfo.fromJson(Map<String, dynamic> json) {
    return StationInfo(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      logo: json['logo'],
      isActive: json['isActive'] ?? false,
    );
  }
}
