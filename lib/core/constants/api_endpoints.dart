import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiEndpoints {
  // Auth Endpoints
  static const String register = '/auth/initiate';
  static const String verifyOtp = '/auth/verify-otp';
  static const String resendOtp = '/auth/initiate';
  static const String refreshAccessToken = '/auth/refresh';
  static const String logout = '/auth/logout';

  // Stations
  static const String stations = '/station/public';

  // Follow
  static String followStation(String stationId) => '/follow/$stationId/toggle';

  // User Profile
  static const String userProfile = '/user/profile';
  static const String userPreferences = '/user/profile/preferences';
  static const String userFcmToken = '/user/profile/fcm-token';

  // Notifications
  static const String notifications = '/notification';
  static const String notificationUnreadCount = '/notification/unread-count';
  static String notificationMarkRead(String id) => '/notification/$id/read';
  static const String notificationMarkAllRead = '/notification/read-all';

  // Country
  static const String countries = '/country';

  // Messages
  static const String messageSend = '/message';
  static const String messageReply = '/message/reply';
  static const String messageThread = '/message/thread';
  static const String messageThreads = '/message/threads';

  /// POST: the listener opened this chat (its unread badge goes away)
  static String messageThreadRead(String stationId) => '/message/threads/$stationId/read';
  static const String messageUploadImage = '/message/upload-image';
  static const String messageUploadAudio = '/message/upload-audio';
  static String messageEdit(String id) => '/message/$id/edit';
  static String messageDeleteForMe(String id) => '/message/$id/delete-for-me';
  static String messageDeleteForEveryone(String id) => '/message/$id/delete-for-everyone';

  // Stickers
  static const String stickerLibrary = '/sticker/library';

  // Credits
  static const String creditBalance = '/credit/balance';
  static const String creditAdd = '/credit/add';
  static const String creditTransactions = '/credit/transactions';

  // Mobile money payments (MTN via PayLeo, Airtel)
  static const String paymentPackages = '/payment/packages';
  static const String paymentInitiate = '/payment/initiate';
  static String paymentStatus(String transactionId) => '/payment/$transactionId';

  // Message Templates
  static const String messageTemplates = '/message-template';

  // Polls
  static const String polls = '/poll';

  // Listener Statements
  static const String statements = '/listener-statement';
  static const String statementKPIs = '/listener-statement/kpis';

  // Shows
  static String activeShow(String stationId) => '/show/active/$stationId';

  // Calls
  static const String callRequest = '/call/request';
  static const String callAccept = '/call/accept';
  static const String callJoin = '/call/join';
  static const String callEnd = '/call/end';
  static const String callCancel = '/call/cancel';
  static const String callHistory = '/call/history';
  static const String callActive = '/call/active';

  // Status
  static String statusFeed(String countryId) => '/status/feed?countryId=$countryId';
  static String statusView(String statusId) => '/status/$statusId/view';
  static String statusLike(String statusId) => '/status/$statusId/like';
  static String statusById(String statusId) => '/status/$statusId';
  static String statusReport(String statusId) => '/status/$statusId/report';
  static const String statusMutes = '/status/mutes';
  static String statusMute(String stationId) => '/status/mutes/$stationId';
  static String statusReplyInfo(String stationId) => '/status/station/$stationId/reply-info';

  // Challenges
  static const String challenges = '/challenge';
  static String challengeById(String id) => '/challenge/$id';
  static String challengeParticipate(String id) => '/challenge/$id/participate';
  static String challengeResult(String id) => '/challenge/$id/result';
  static const String myChallengeParticipations = '/challenge/my-participations';

  // Channel Polls
  static const String channelPolls = '/channel-poll';
  static String channelPollById(String id) => '/channel-poll/$id';
  static String channelPollVote(String id) => '/channel-poll/$id/vote';
  static String channelPollResults(String id) => '/channel-poll/$id/results';

  // MinIO Media Helper
  static String minioImageUrl(String path) {
    if (path.isEmpty) return '';

    final minioUrl = dotenv.get(
      'MINIO_URL',
      fallback: 'https://media.studiopass.africa/studiopass',
    );
    final isProduction = minioUrl.contains('studiopass.africa') ||
        minioUrl.contains('joura.info');

    // Handle full HTTP URLs
    if (path.startsWith('http')) {
      if (isProduction) {
        if (path.contains(':9000/studiopass/')) {
          return path.replaceFirst(
            RegExp(r'^http://[^/]+:9000/studiopass/'),
            'https://media.studiopass.africa/studiopass/',
          );
        }
        if (path.contains('72.60.26.180') || path.contains('195.35.1.37')) {
          return path.replaceFirst(
            RegExp(r'^http://(72\.60\.26\.180|195\.35\.1\.37)(:9000)?/'),
            'https://media.studiopass.africa/',
          );
        }
        if (path.startsWith('http://')) {
          return path.replaceFirst('http://', 'https://');
        }
      }
      return path;
    }

    // Strip leading "studiopass/" or "/" from the relative path
    final cleanPath = path.startsWith('studiopass/')
        ? path.substring('studiopass/'.length)
        : (path.startsWith('/') ? path.substring(1) : path);

    // Normalize base URL and guarantee bucket name is present
    var cleanBase = minioUrl.endsWith('/') ? minioUrl.substring(0, minioUrl.length - 1) : minioUrl;
    if (!cleanBase.endsWith('/studiopass')) {
      cleanBase = '$cleanBase/studiopass';
    }

    return '$cleanBase/$cleanPath';
  }
}
