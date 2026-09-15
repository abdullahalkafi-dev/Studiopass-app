class PollOption {
  final String label;
  final String? imageUrl;
  final int votes;

  PollOption({required this.label, this.imageUrl, this.votes = 0});

  PollOption copyWith({String? label, String? imageUrl, int? votes}) {
    return PollOption(
      label: label ?? this.label,
      imageUrl: imageUrl ?? this.imageUrl,
      votes: votes ?? this.votes,
    );
  }

  factory PollOption.fromJson(Map<String, dynamic> json) {
    return PollOption(
      label: json['label'] ?? '',
      imageUrl: json['imageUrl'] ?? json['image'],
      votes: json['votes'] ?? 0,
    );
  }
}

class PollModel {
  final String id;
  final String stationId;
  final String? stationName;
  final String? showId;
  final String? showName;
  final String question;
  final List<PollOption> options;
  final String status;
  final int totalVotes;
  final String? createdBy;
  final DateTime? expiresAt;
  final DateTime createdAt;
  final bool isVotedByMe;
  final int? selectedOptionIndex;

  PollModel({
    required this.id,
    required this.stationId,
    this.stationName,
    this.showId,
    this.showName,
    required this.question,
    required this.options,
    this.status = "active",
    this.totalVotes = 0,
    this.createdBy,
    this.expiresAt,
    required this.createdAt,
    this.isVotedByMe = false,
    this.selectedOptionIndex,
  });

  bool get isActive => status == "active";
  bool get isCompleted => status == "completed";
  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  PollModel copyWith({
    String? id,
    String? stationId,
    String? stationName,
    String? showId,
    String? showName,
    String? question,
    List<PollOption>? options,
    String? status,
    int? totalVotes,
    String? createdBy,
    DateTime? expiresAt,
    DateTime? createdAt,
    bool? isVotedByMe,
    int? selectedOptionIndex,
  }) {
    return PollModel(
      id: id ?? this.id,
      stationId: stationId ?? this.stationId,
      stationName: stationName ?? this.stationName,
      showId: showId ?? this.showId,
      showName: showName ?? this.showName,
      question: question ?? this.question,
      options: options ?? this.options,
      status: status ?? this.status,
      totalVotes: totalVotes ?? this.totalVotes,
      createdBy: createdBy ?? this.createdBy,
      expiresAt: expiresAt ?? this.expiresAt,
      createdAt: createdAt ?? this.createdAt,
      isVotedByMe: isVotedByMe ?? this.isVotedByMe,
      selectedOptionIndex: selectedOptionIndex ?? this.selectedOptionIndex,
    );
  }

  String get expiryLabel {
    if (expiresAt == null) return 'No limit';
    final now = DateTime.now();
    final diff = expiresAt!.difference(now);
    if (diff.isNegative) return 'Expired';
    final hours = diff.inHours;
    final minutes = diff.inMinutes.remainder(60);
    if (hours >= 24) {
      final days = hours ~/ 24;
      return '${days}d ${hours % 24}h left';
    }
    return '${hours}h ${minutes}m left';
  }

  factory PollModel.fromJson(Map<String, dynamic> json) {
    return PollModel(
      id: json['_id'] ?? json['id'] ?? '',
      stationId: json['station'] is Map
          ? json['station']['_id'] ?? json['station']['id'] ?? ''
          : json['station'] ?? '',
      stationName: json['station'] is Map ? json['station']['name'] : null,
      showId: json['show'] is Map ? json['show']['_id'] : json['show'],
      showName: json['show'] is Map ? json['show']['name'] : null,
      question: json['question'] ?? '',
      options: (json['options'] as List?)
              ?.map((o) => PollOption.fromJson(o as Map<String, dynamic>))
              .toList() ??
          [],
      status: json['status'] ?? 'active',
      totalVotes: json['totalVotes'] ?? 0,
      createdBy: json['createdBy'] is Map
          ? json['createdBy']['fullName']
          : json['createdBy'],
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'])
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      isVotedByMe: json['isVotedByMe'] == true,
      selectedOptionIndex: json['selectedOptionIndex'],
    );
  }
}
