class StationModel {
  final String id;
  final String name;
  final String stationCode;
  final String category; // "radio", "tv", "channel"
  final String? channelType; // "challenges", "polls", "message_chat" (only for channels)
  final String? description;
  final String? logo;
  final String? coverImage;
  final String? countryName;
  final bool isLive;
  final String? currentShowName;
  final bool isVerified;
  final int followersCount;
  final bool isFollowing;
  final bool hasActiveChallenge;
  final int activeChallengeCount;
  final bool isActive;
  final String? website;
  final String? facebookUrl;
  final String? instagramUrl;

  /// True when the station has at least one public link to show
  bool get hasLinks =>
      [website, facebookUrl, instagramUrl].any((l) => l != null && l.trim().isNotEmpty);

  StationModel({
    required this.id,
    required this.name,
    required this.stationCode,
    required this.category,
    this.channelType,
    this.description,
    this.logo,
    this.coverImage,
    this.countryName,
    required this.isLive,
    this.currentShowName,
    required this.isVerified,
    required this.followersCount,
    required this.isFollowing,
    this.hasActiveChallenge = false,
    this.activeChallengeCount = 0,
    this.isActive = false,
    this.website,
    this.facebookUrl,
    this.instagramUrl,
  });

  StationModel copyWith({
    String? id,
    String? name,
    String? stationCode,
    String? category,
    String? channelType,
    String? description,
    String? logo,
    String? coverImage,
    String? countryName,
    bool? isLive,
    String? currentShowName,
    bool? isVerified,
    int? followersCount,
    bool? isFollowing,
    bool? hasActiveChallenge,
    int? activeChallengeCount,
    bool? isActive,
  }) {
    return StationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      stationCode: stationCode ?? this.stationCode,
      category: category ?? this.category,
      channelType: channelType ?? this.channelType,
      description: description ?? this.description,
      logo: logo ?? this.logo,
      coverImage: coverImage ?? this.coverImage,
      countryName: countryName ?? this.countryName,
      isLive: isLive ?? this.isLive,
      currentShowName: currentShowName ?? this.currentShowName,
      isVerified: isVerified ?? this.isVerified,
      followersCount: followersCount ?? this.followersCount,
      isFollowing: isFollowing ?? this.isFollowing,
      hasActiveChallenge: hasActiveChallenge ?? this.hasActiveChallenge,
      activeChallengeCount: activeChallengeCount ?? this.activeChallengeCount,
      isActive: isActive ?? this.isActive,
      website: website,
      facebookUrl: facebookUrl,
      instagramUrl: instagramUrl,
    );
  }

  factory StationModel.fromJson(Map<String, dynamic> json) {
    return StationModel(
      id: json['id'] ?? json['_id'] ?? '',
      name: json['name'] ?? '',
      stationCode: json['stationCode'] ?? '',
      category: json['category'] ?? '',
      channelType: json['channelType'],
      description: json['description'],
      logo: json['logo'],
      coverImage: json['coverImage'],
      countryName: json['country'] is Map ? json['country']['name'] : json['country'],
      isLive: json['isLive'] ?? false,
      currentShowName: json['currentShowName'] ?? json['activeShowName'],
      isActive: json['isActive'] ?? false,
      isVerified: json['isVerified'] ?? false,
      followersCount: json['followersCount'] ?? 0,
      isFollowing: json['isFollowing'] ?? false,
      hasActiveChallenge: json['hasActiveChallenge'] ?? false,
      activeChallengeCount: json['activeChallengeCount'] ?? 0,
      website: json['website'] is String ? json['website'] : null,
      facebookUrl: json['socialLinks'] is Map ? json['socialLinks']['facebook'] as String? : null,
      instagramUrl: json['socialLinks'] is Map ? json['socialLinks']['instagram'] as String? : null,
    );
  }
}
