class UserModel {
  final String id;
  final String fullName;
  final String? avatar;
  final String? email;
  final String? phone;
  final String? phoneCountryCode;
  final String? countryName;
  final String? countryId;
  final String? timezone;
  final String role;
  final bool profileCompleted;
  final UserPreferences preferences;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserModel({
    required this.id,
    this.fullName = '',
    this.avatar,
    this.email,
    this.phone,
    this.phoneCountryCode,
    this.countryName,
    this.countryId,
    this.timezone,
    required this.role,
    this.profileCompleted = false,
    this.preferences = const UserPreferences(),
    this.createdAt,
    this.updatedAt,
  });

  UserModel copyWith({
    String? id,
    String? fullName,
    String? avatar,
    String? email,
    String? phone,
    String? phoneCountryCode,
    String? countryName,
    String? countryId,
    String? timezone,
    String? role,
    bool? profileCompleted,
    UserPreferences? preferences,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      avatar: avatar ?? this.avatar,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      phoneCountryCode: phoneCountryCode ?? this.phoneCountryCode,
      countryName: countryName ?? this.countryName,
      countryId: countryId ?? this.countryId,
      timezone: timezone ?? this.timezone,
      role: role ?? this.role,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      preferences: preferences ?? this.preferences,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final prefs = json['preferences'];
    return UserModel(
      id: json['id'] ?? '',
      fullName: json['fullName'] ?? '',
      avatar: json['avatar'],
      email: json['email'],
      phone: json['phone'],
      phoneCountryCode: json['phoneCountryCode'],
      countryName: json['countryName'],
      countryId: json['countryId'],
      timezone: json['timezone'],
      role: json['role'] ?? 'user',
      profileCompleted: json['profileCompleted'] ?? false,
      preferences: prefs != null
          ? UserPreferences.fromJson(prefs)
          : const UserPreferences(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'avatar': avatar,
        'email': email,
        'phone': phone,
        'phoneCountryCode': phoneCountryCode,
        'countryName': countryName,
        'countryId': countryId,
        'timezone': timezone,
        'role': role,
        'profileCompleted': profileCompleted,
        'preferences': preferences.toJson(),
      };
}

class UserPreferences {
  final String theme;
  final String language;

  const UserPreferences({
    this.theme = 'default',
    this.language = 'english',
  });

  UserPreferences copyWith({String? theme, String? language}) {
    return UserPreferences(
      theme: theme ?? this.theme,
      language: language ?? this.language,
    );
  }

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      theme: json['theme'] ?? 'default',
      language: json['language'] ?? 'english',
    );
  }

  Map<String, dynamic> toJson() => {
        'theme': theme,
        'language': language,
      };
}
