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

  // Country
  static const String countries = '/country';
}
