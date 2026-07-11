abstract class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String main = '/main';
  static const String login = '/login';
  static const String otp = '/otp';
  static const String search = '/search';

  // Station
  static const String stationDetail = '/station/:id';

  // Chat
  static const String chatConversation = '/chat/:id';

  // Polls
  static const String polls = '/polls';

  // Listener Statements
  static const String statements = '/statements';

  // Profile
  static const String profile = '/profile';
  static const String accountInformation = '/profile/account-information';
  static const String preferences = '/profile/preferences';
  static const String about = '/profile/about';
  static const String paymentHistory = '/profile/payment-history';
  static const String subscriptions = '/profile/subscriptions';

  // Calls
  static const String call = '/call';
  static const String callQueue = '/call/queue';
}
