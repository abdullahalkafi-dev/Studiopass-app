class ChannelPollModel {
  final String id;
  final String stationId;
  final String title;
  final String? description;
  final List<PollCategory> categories;
  final String status;
  final String billingMode;
  final int creditCost;
  final DateTime startDate;
  final DateTime endDate;
  final int totalVotes;

  ChannelPollModel({
    required this.id,
    required this.stationId,
    required this.title,
    this.description,
    required this.categories,
    required this.status,
    required this.billingMode,
    required this.creditCost,
    required this.startDate,
    required this.endDate,
    required this.totalVotes,
  });

  bool get isActive => status == 'active';

  factory ChannelPollModel.fromJson(Map<String, dynamic> json) {
    String resolvedStationId = '';
    if (json['station'] is Map) {
      resolvedStationId = json['station']['_id'] ?? json['station']['id'] ?? '';
    } else if (json['station'] != null) {
      resolvedStationId = json['station'].toString();
    }

    return ChannelPollModel(
      id: json['id'] ?? json['_id'] ?? '',
      stationId: resolvedStationId,
      title: json['title'] ?? '',
      description: json['description'],
      categories: (json['categories'] as List? ?? [])
          .map((c) => PollCategory.fromJson(c))
          .toList(),
      status: json['status'] ?? 'draft',
      billingMode: json['billingMode'] ?? 'free',
      creditCost: json['creditCost'] ?? 0,
      startDate: json['startDate'] != null
          ? (DateTime.tryParse(json['startDate'].toString()) ?? DateTime.now())
          : DateTime.now(),
      endDate: json['endDate'] != null
          ? (DateTime.tryParse(json['endDate'].toString()) ?? DateTime.now())
          : DateTime.now(),
      totalVotes: json['totalVotes'] ?? 0,
    );
  }
}

class PollCategory {
  final String name;
  final List<PollNominee> nominees;

  PollCategory({required this.name, required this.nominees});

  factory PollCategory.fromJson(Map<String, dynamic> json) {
    return PollCategory(
      name: json['name'] ?? '',
      nominees: (json['nominees'] as List? ?? [])
          .map((n) => PollNominee.fromJson(n))
          .toList(),
    );
  }
}

class PollNominee {
  final String name;
  final String? photo;
  final String? description;
  final int voteCount;
  final double percentage;
  final bool isVotedByMe;

  PollNominee({
    required this.name,
    this.photo,
    this.description,
    this.voteCount = 0,
    this.percentage = 0,
    this.isVotedByMe = false,
  });

  factory PollNominee.fromJson(Map<String, dynamic> json) {
    return PollNominee(
      name: json['name'] ?? '',
      photo: json['photo'],
      description: json['description'],
      voteCount: json['voteCount'] ?? 0,
      percentage: (json['percentage'] ?? 0).toDouble(),
      isVotedByMe: json['isVotedByMe'] ?? false,
    );
  }
}
