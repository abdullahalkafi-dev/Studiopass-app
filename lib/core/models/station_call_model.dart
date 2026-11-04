/// One of the listener's calls with a station, shown as a card in that station's chat.
class StationCallModel {
  final String id;
  final String status; // queued | answered | completed | missed | cancelled | rejected
  final DateTime startedAt;
  final int? durationSeconds;
  final String? showName;

  const StationCallModel({
    required this.id,
    required this.status,
    required this.startedAt,
    this.durationSeconds,
    this.showName,
  });

  factory StationCallModel.fromJson(Map<String, dynamic> json) {
    final show = json['show'];
    final rawDuration = json['duration'];
    return StationCallModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      status: (json['status'] ?? '').toString().toLowerCase(),
      startedAt: DateTime.tryParse((json['startedAt'] ?? json['createdAt'] ?? '').toString())?.toLocal() ??
          DateTime.now(),
      durationSeconds: rawDuration is num ? rawDuration.round() : int.tryParse('${rawDuration ?? ''}'),
      showName: show is Map ? show['name']?.toString() : null,
    );
  }

  /// The call reached the studio (connected at some point)
  bool get wasConnected => status == 'completed' || status == 'answered';

  /// Still waiting or on air right now
  bool get isOngoing => status == 'queued' || status == 'answered';

  /// The second line of the card: length, or what happened
  String get summary {
    switch (status) {
      case 'completed':
      case 'answered':
        final s = durationSeconds ?? 0;
        if (status == 'answered' && s == 0) return 'On air';
        if (s < 60) return '$s sec';
        final m = (s / 60).round();
        return '$m min';
      case 'queued':
        return 'Waiting…';
      case 'cancelled':
        return 'Cancelled · refunded';
      case 'rejected':
        return 'Declined · refunded';
      case 'missed':
      default:
        return 'Missed · refunded';
    }
  }
}
