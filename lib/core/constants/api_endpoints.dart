class ApiEndpoints {
  // Auth Endpoints
  static const String register = '/auth/initiate';
  static const String verifyOtp = '/auth/verify-otp';
  static const String resendOtp = '/auth/initiate';
  static const String refreshAccessToken = '/auth/refresh';

  // Stations
  static const String stations = '/station/public';

  // Follow
  static String followStation(String stationId) => '/follow/$stationId/toggle';

  // User Profile
  static const String userProfile = '/user/profile';
  static const String userPreferences = '/user/profile/preferences';
  static const String userFcmToken = '/user/profile/fcm-token';

  // Country
  static const String countries = '/country';

  // Messages
  static const String messageSend = '/message';
  static const String messageReply = '/message/reply';
  static const String messageThread = '/message/thread';
  static const String messageThreads = '/message/threads';
  static const String messageUploadImage = '/message/upload-image';

  // Credits
  static const String creditBalance = '/credit/balance';
  static const String creditAdd = '/credit/add';
  static const String creditTransactions = '/credit/transactions';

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
}
