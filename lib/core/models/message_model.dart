import 'package:studiopass/core/constants/api_endpoints.dart';

/// The station status a message answers, copied by the server when it was sent (the status itself expires).
class StatusQuote {
  final String statusId;
  final String text;

  /// Raw media path, or a bundled sticker path when [mediaType] is 'sticker'
  final String? thumbnail;
  final String mediaType;

  const StatusQuote({required this.statusId, this.text = '', this.thumbnail, this.mediaType = 'text'});

  /// Null when the field is missing (older messages, older server) or unusable.
  static StatusQuote? tryParse(dynamic json) {
    if (json is! Map) return null;
    final id = json['statusId']?.toString() ?? '';
    if (id.isEmpty) return null;
    final thumbnail = json['thumbnail']?.toString() ?? '';
    return StatusQuote(
      statusId: id,
      text: json['text']?.toString() ?? '',
      thumbnail: thumbnail.isEmpty ? null : thumbnail,
      mediaType: json['mediaType']?.toString() ?? 'text',
    );
  }
}

class MessageModel {
  final String id;
  final String conversationId;
  final String senderId;
  final String? text;
  final String? imageUrl;
  final String? audioUrl;
  final String? stickerUrl;
  final int? audioDuration;
  /// Loudness bars of a voice note (0..1), recorded on the sender's phone; null for older notes
  final List<double>? waveform;
  final String? mediaType;
  final DateTime timestamp;
  final bool isRead;
  final bool isSentByMe;
  final String? showName;
  final String? senderName;
  final bool isUploading;
  final double? uploadProgress;
  final bool isFailed;
  final bool isEdited;
  final bool deletedForEveryone;
  /// Local file path for a voice note still uploading
  final String? localAudioPath;

  /// Set when this message is a reply to a station status
  final StatusQuote? replyToStatus;

  MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    this.text,
    this.imageUrl,
    this.audioUrl,
    this.stickerUrl,
    this.audioDuration,
    this.waveform,
    this.mediaType,
    required this.timestamp,
    this.isRead = false,
    required this.isSentByMe,
    this.showName,
    this.senderName,
    this.isUploading = false,
    this.uploadProgress,
    this.isFailed = false,
    this.isEdited = false,
    this.deletedForEveryone = false,
    this.localAudioPath,
    this.replyToStatus,
  });

  MessageModel copyWith({
    String? id,
    String? conversationId,
    String? senderId,
    String? text,
    String? imageUrl,
    String? audioUrl,
    String? stickerUrl,
    int? audioDuration,
    List<double>? waveform,
    String? mediaType,
    DateTime? timestamp,
    bool? isRead,
    bool? isSentByMe,
    String? showName,
    String? senderName,
    bool? isUploading,
    double? uploadProgress,
    bool? isFailed,
    bool? isEdited,
    bool? deletedForEveryone,
    String? localAudioPath,
  }) {
    return MessageModel(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      text: text ?? this.text,
      imageUrl: imageUrl ?? this.imageUrl,
      audioUrl: audioUrl ?? this.audioUrl,
      stickerUrl: stickerUrl ?? this.stickerUrl,
      audioDuration: audioDuration ?? this.audioDuration,
      waveform: waveform ?? this.waveform,
      mediaType: mediaType ?? this.mediaType,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      isSentByMe: isSentByMe ?? this.isSentByMe,
      showName: showName ?? this.showName,
      senderName: senderName ?? this.senderName,
      isUploading: isUploading ?? this.isUploading,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      isFailed: isFailed ?? this.isFailed,
      isEdited: isEdited ?? this.isEdited,
      deletedForEveryone: deletedForEveryone ?? this.deletedForEveryone,
      localAudioPath: localAudioPath ?? this.localAudioPath,
      replyToStatus: replyToStatus,
    );
  }

  static String _extractStationId(Map<String, dynamic> json) {
    final raw = json['conversationId'] ?? json['stationId'] ?? json['station'];
    if (raw == null) return '';
    if (raw is Map) {
      return raw['_id']?.toString() ?? raw['id']?.toString() ?? '';
    }
    return raw.toString();
  }

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    final rawImg = json['imageUrl'] ?? json['image'];
    final parsedImg = (rawImg != null && rawImg.toString().isNotEmpty)
        ? ApiEndpoints.minioImageUrl(rawImg.toString())
        : null;

    final rawAudio = json['audioUrl'] ?? json['audio'];
    final parsedAudio = (rawAudio != null && rawAudio.toString().isNotEmpty)
        ? ApiEndpoints.minioImageUrl(rawAudio.toString())
        : null;

    // Stickers may be local asset paths (/stickers/x.svg) or full URLs
    String? parsedSticker = json['stickerUrl']?.toString();
    if (parsedSticker != null && parsedSticker.isNotEmpty) {
      if (parsedSticker.startsWith('http')) {
        parsedSticker = ApiEndpoints.minioImageUrl(parsedSticker);
      }
      // Keep relative /stickers/*.svg as-is for asset mapping helper
    } else {
      parsedSticker = null;
    }

    final duration = json['audioDuration'] != null
        ? int.tryParse(json['audioDuration'].toString())
        : null;

    final rawWave = json['waveform'];
    final waveform = rawWave is List && rawWave.isNotEmpty
        ? rawWave
            .map((v) => (v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0.0).clamp(0.0, 1.0))
            .toList()
        : null;

    final type = json['mediaType']?.toString() ??
        (parsedSticker != null
            ? 'sticker'
            : (parsedAudio != null
                ? 'audio'
                : (parsedImg != null ? 'image' : 'text')));

    return MessageModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      conversationId: _extractStationId(json),
      senderId: (json['senderId'] ?? json['senderType'] ?? '').toString(),
      text: json['text'] ?? json['content'],
      imageUrl: parsedImg,
      audioUrl: parsedAudio,
      stickerUrl: parsedSticker,
      audioDuration: duration,
      waveform: waveform,
      mediaType: type,
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now()
          : (json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
              : DateTime.now()),
      isRead: json['isRead'] ?? json['isReplied'] ?? false,
      isSentByMe: json['isSentByMe'] ?? (json['senderType'] == 'user'),
      showName: json['showName'],
      senderName: json['senderName'],
      isEdited: json['isEdited'] == true,
      deletedForEveryone: json['deletedForEveryone'] == true,
      replyToStatus: StatusQuote.tryParse(json['replyToStatus']),
    );
  }
}
