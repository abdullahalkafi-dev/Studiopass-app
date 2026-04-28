class BroadcastModel {
  final String id;
  final String name;
  final String type;
  final String description;
  final String? country;
  final String? mottoLine;
  final String logo;
  final String coverImage;
  final String streamUrl;
  final List<String> category;
  final String? website;
  final Map<String, dynamic>? socialLinks;
  final bool isLive;
  final int followersCount;
  final bool isActive;
  final bool isVerified;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  BroadcastModel({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    this.country,
    this.mottoLine,
    required this.logo,
    required this.coverImage,
    required this.streamUrl,
    required this.category,
    this.website,
    this.socialLinks,
    required this.isLive,
    required this.followersCount,
    required this.isActive,
    required this.isVerified,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BroadcastModel.fromJson(Map<String, dynamic> json) {
    return BroadcastModel(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? '',
      description: json['description'] ?? '',
      country: json['country'],
      mottoLine: json['mottoLine'],
      logo: json['logo'] ?? '',
      coverImage: json['coverImage'] ?? '',
      streamUrl: json['streamUrl'] ?? '',
      category: json['category'] != null
          ? List<String>.from(json['category'])
          : [],
      website: json['website'],
      socialLinks: json['socialLinks'],
      isLive: json['isLive'] ?? false,
      followersCount: json['followersCount'] ?? 0,
      isActive: json['isActive'] ?? false,
      isVerified: json['isVerified'] ?? false,
      createdBy: json['createdBy'] ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now(),
    );
  }
}
