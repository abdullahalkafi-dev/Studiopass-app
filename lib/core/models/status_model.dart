class StatusModel {
  final String id;
  final String stationId;
  final String? createdBy;
  final String type;
  final String content;
  final String? media;
  final StatusTopFan? topFan;
  final String? weekStart;
  final String? weekEnd;
  final DateTime expiresAt;
  final int viewCount;
  final DateTime createdAt;

  StatusModel({
    required this.id,
    required this.stationId,
    this.createdBy,
    required this.type,
    required this.content,
    this.media,
    this.topFan,
    this.weekStart,
    this.weekEnd,
    required this.expiresAt,
    this.viewCount = 0,
    required this.createdAt,
  });

  bool get isActive => DateTime.now().isBefore(expiresAt);
  bool get hasMedia => media != null && media!.isNotEmpty;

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
      topFan: json['topFan'] != null && (json['topFan'] as Map).isNotEmpty
          ? StatusTopFan.fromJson(json['topFan'])
          : null,
      weekStart: json['weekStart'],
      weekEnd: json['weekEnd'],
      expiresAt: DateTime.tryParse(json['expiresAt'] ?? '') ?? DateTime.now(),
      viewCount: json['viewCount'] ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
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
    // Station info comes flattened from aggregation: stationName, stationLogo, stationIsVerified
    // Or from nested station object
    final stationInfo = StationInfo(
      id: json['station'] is Map ? json['station']['_id'] ?? '' : json['station'] ?? '',
      name: json['stationName'] ?? (json['station'] is Map ? json['station']['name'] ?? '' : ''),
      logo: json['stationLogo'] ?? (json['station'] is Map ? json['station']['logo'] : null),
      isVerified: json['stationIsVerified'] ?? (json['station'] is Map ? json['station']['isVerified'] ?? false : false),
    );

    final statusesList = json['statuses'] as List<dynamic>? ?? [];

    return StationWithStatuses(
      station: stationInfo,
      statuses: statusesList
          .map((s) => StatusModel.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  StatusModel? get latestStatus => statuses.isNotEmpty ? statuses.first : null;
}

class StationInfo {
  final String id;
  final String name;
  final String? logo;
  final bool isVerified;

  StationInfo({
    required this.id,
    required this.name,
    this.logo,
    this.isVerified = false,
  });

  factory StationInfo.fromJson(Map<String, dynamic> json) {
    return StationInfo(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      logo: json['logo'],
      isVerified: json['isVerified'] ?? false,
    );
  }
}
