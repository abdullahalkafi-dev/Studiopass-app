class StationModel {
  final String id;
  final String name;
  final String stationCode;
  final String category; // "radio", "tv", "channel"
  final String? description;
  final String? logo;
  final String? coverImage;
  final String? countryName;
  final bool isLive;
  final bool isVerified;
  final int followersCount;
  final bool isFollowing;

  StationModel({
    required this.id,
    required this.name,
    required this.stationCode,
    required this.category,
    this.description,
    this.logo,
    this.coverImage,
    this.countryName,
    required this.isLive,
    required this.isVerified,
    required this.followersCount,
    required this.isFollowing,
  });

  StationModel copyWith({
    String? id,
    String? name,
    String? stationCode,
    String? category,
    String? description,
    String? logo,
    String? coverImage,
    String? countryName,
    bool? isLive,
    bool? isVerified,
    int? followersCount,
    bool? isFollowing,
  }) {
    return StationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      stationCode: stationCode ?? this.stationCode,
      category: category ?? this.category,
      description: description ?? this.description,
      logo: logo ?? this.logo,
      coverImage: coverImage ?? this.coverImage,
      countryName: countryName ?? this.countryName,
      isLive: isLive ?? this.isLive,
      isVerified: isVerified ?? this.isVerified,
      followersCount: followersCount ?? this.followersCount,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }

  factory StationModel.fromJson(Map<String, dynamic> json) {
    return StationModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      stationCode: json['stationCode'] ?? '',
      category: json['category'] ?? '',
      description: json['description'],
      logo: json['logo'],
      coverImage: json['coverImage'],
      countryName: json['country'] is Map ? json['country']['name'] : json['country'],
      isLive: json['isLive'] ?? false,
      isVerified: json['isVerified'] ?? false,
      followersCount: json['followersCount'] ?? 0,
      isFollowing: json['isFollowing'] ?? false,
    );
  }
}
