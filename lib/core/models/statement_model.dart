class StatementModel {
  final String id;
  final String statementId;
  final String? userId;
  final String type;
  final String msisdn;
  final String? stationId;
  final String stationRef;
  final String mediaStation;
  final String? showId;
  final String? showName;
  final double amount;
  final String currency;
  final String? currencySymbol;
  final int creditsUsed;
  final String? countryId;
  final String? operator;
  final String ticket;
  final String status;
  final DateTime createdAt;

  StatementModel({
    required this.id,
    required this.statementId,
    this.userId,
    required this.type,
    required this.msisdn,
    this.stationId,
    required this.stationRef,
    required this.mediaStation,
    this.showId,
    this.showName,
    required this.amount,
    required this.currency,
    this.currencySymbol,
    this.creditsUsed = 1,
    this.countryId,
    this.operator,
    required this.ticket,
    required this.status,
    required this.createdAt,
  });

  String get maskedMsisdn {
    if (msisdn.length <= 5) return msisdn;
    return '${msisdn.substring(0, 5)}****${msisdn.substring(msisdn.length - 3)}';
  }

  factory StatementModel.fromJson(Map<String, dynamic> json) {
    return StatementModel(
      id: json['_id'] ?? json['id'] ?? '',
      statementId: json['statementId'] ?? '',
      userId: json['user'] is Map ? json['user']['_id'] : json['user'],
      type: json['type'] ?? 'Message',
      msisdn: json['msisdn'] ?? '',
      stationId: json['station'] is Map
          ? json['station']['_id']
          : json['station'],
      stationRef: json['stationRef'] ?? '',
      mediaStation: json['mediaStation'] ?? '',
      showId: json['show'] is Map ? json['show']['_id'] : json['show'],
      showName: json['show'] is Map ? json['show']['name'] : json['showName'],
      amount: (json['amount'] ?? 0).toDouble(),
      currency: json['currency'] ?? '',
      currencySymbol: json['currencySymbol'] ?? '',
      creditsUsed: json['creditsUsed'] ?? 1,
      countryId: json['country'] is Map
          ? json['country']['_id']
          : json['country'],
      operator: json['operator'],
      ticket: json['ticket'] ?? '',
      status: json['status'] ?? 'Successful',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }
}
