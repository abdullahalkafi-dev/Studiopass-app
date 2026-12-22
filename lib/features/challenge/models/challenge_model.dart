class ChallengeModel {
  final String id;
  final String stationId;
  final String title;
  final String type; // "quiz", "fastest_answer", "question_of_day"
  final String description;
  final String? instructions;
  final DateTime startDate;
  final String startTime;
  final DateTime endDate;
  final String endTime;
  /// Exact UTC instants when backend provides them (preferred).
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool hasParticipated;
  final List<ChallengeQuestion> questions;
  final String status;
  final String billingMode;
  final int creditCost;
  final int totalParticipants;
  final String rewardText;
  final String? prizeTypeKey;
  final String? prizeLabel;
  final String? prizeValue;
  final String? currency;
  final int numberOfWinners;
  final String? sponsorName;
  /// Optional banner photo (MinIO path) for the challenge card.
  final String? coverImage;
  final String? collectionInstructions;

  ChallengeModel({
    required this.id,
    required this.stationId,
    required this.title,
    required this.type,
    required this.description,
    this.instructions,
    required this.startDate,
    required this.startTime,
    required this.endDate,
    required this.endTime,
    this.startsAt,
    this.endsAt,
    this.hasParticipated = false,
    required this.questions,
    required this.status,
    required this.billingMode,
    required this.creditCost,
    required this.totalParticipants,
    required this.rewardText,
    this.prizeTypeKey,
    this.prizeLabel,
    this.prizeValue,
    this.currency,
    this.numberOfWinners = 1,
    this.sponsorName,
    this.coverImage,
    this.collectionInstructions,
  });

  bool get isActive => status == 'active';
  bool get isCompleted => status == 'completed';

  ChallengeModel copyWith({bool? hasParticipated, int? totalParticipants}) {
    return ChallengeModel(
      id: id,
      stationId: stationId,
      title: title,
      type: type,
      description: description,
      instructions: instructions,
      startDate: startDate,
      startTime: startTime,
      endDate: endDate,
      endTime: endTime,
      startsAt: startsAt,
      endsAt: endsAt,
      hasParticipated: hasParticipated ?? this.hasParticipated,
      questions: questions,
      status: status,
      billingMode: billingMode,
      creditCost: creditCost,
      totalParticipants: totalParticipants ?? this.totalParticipants,
      rewardText: rewardText,
      prizeTypeKey: prizeTypeKey,
      prizeLabel: prizeLabel,
      prizeValue: prizeValue,
      currency: currency,
      numberOfWinners: numberOfWinners,
      sponsorName: sponsorName,
      coverImage: coverImage,
      collectionInstructions: collectionInstructions,
    );
  }

  String get prizeDisplay {
    if (prizeLabel != null && prizeValue != null) {
      return currency != null ? '$prizeLabel ($currency $prizeValue)' : '$prizeLabel ($prizeValue)';
    }
    return rewardText.isNotEmpty ? rewardText : 'Standard Prize';
  }

  String get typeLabel {
    switch (type) {
      case 'quiz':
        return 'Quiz';
      case 'fastest_answer':
        return 'Fastest Answer';
      case 'question_of_day':
        return 'Question of Day';
      default:
        return type;
    }
  }

  factory ChallengeModel.fromJson(Map<String, dynamic> json) {
    return ChallengeModel(
      id: json['id'] ?? json['_id'] ?? '',
      stationId: json['station'] is Map
          ? (json['station']['_id'] ?? '')
          : (json['station'] ?? ''),
      title: json['title'] ?? '',
      type: json['type'] ?? '',
      description: json['description'] ?? '',
      instructions: json['instructions'],
      startDate: _safeParseDate(json['startDate']),
      startTime: json['startTime'] ?? '',
      endDate: _safeParseDate(json['endDate']),
      endTime: json['endTime'] ?? '',
      startsAt: json['startsAt'] != null ? DateTime.tryParse(json['startsAt'].toString()) : null,
      endsAt: json['endsAt'] != null ? DateTime.tryParse(json['endsAt'].toString()) : null,
      hasParticipated: json['hasParticipated'] == true,
      questions: (json['questions'] as List? ?? [])
          .map((q) => ChallengeQuestion.fromJson(q))
          .toList(),
      status: json['status'] ?? 'draft',
      billingMode: json['billingMode'] ?? 'free',
      creditCost: json['creditCost'] ?? 0,
      totalParticipants: json['totalParticipants'] ?? 0,
      rewardText: json['rewardText'] ?? '',
      prizeTypeKey: json['prizeTypeKey'],
      prizeLabel: json['prizeLabel'],
      prizeValue: json['prizeValue'],
      currency: json['currency'],
      numberOfWinners: json['numberOfWinners'] ?? 1,
      sponsorName: json['sponsorName'],
      coverImage: json['coverImage'] is String && (json['coverImage'] as String).isNotEmpty
          ? json['coverImage']
          : null,
      collectionInstructions: json['collectionInstructions'],
    );
  }

  static DateTime _safeParseDate(dynamic value) {
    if (value == null || value is! String || value.isEmpty) return DateTime.now();
    try {
      return DateTime.parse(value);
    } catch (_) {
      return DateTime.now();
    }
  }
}

class ChallengeQuestion {
  final String text;
  final List<ChallengeOption> options;
  final int? timeLimit;

  ChallengeQuestion({
    required this.text,
    required this.options,
    this.timeLimit,
  });

  factory ChallengeQuestion.fromJson(Map<String, dynamic> json) {
    return ChallengeQuestion(
      text: json['text'] ?? '',
      options: (json['options'] as List? ?? [])
          .map((o) => ChallengeOption.fromJson(o))
          .toList(),
      timeLimit: (json['timeLimit'] as num?)?.toInt(),
    );
  }
}

class ChallengeOption {
  final String label;
  // isCorrect is NOT sent to app — only known after submission

  ChallengeOption({required this.label});

  factory ChallengeOption.fromJson(Map<String, dynamic> json) {
    return ChallengeOption(label: json['label'] ?? '');
  }
}
