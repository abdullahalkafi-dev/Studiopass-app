abstract class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String main = '/main';
  static const String login = '/login';
  static const String otp = '/otp';
  static const String search = '/search';
  static const String notifications = '/notifications';

  // Station
  static const String stationDetail = '/station/:id';

  // Chat
  static const String chatConversation = '/chat/:id';

  // Polls
  static const String polls = '/polls';

  // Channel Polls
  static const String channelPolls = '/channel-polls';
  static const String channelPollDetail = '/channel-polls/:id';
  static const String channelPollResult = '/channel-polls/:id/results';

  // Challenges
  static const String challenges = '/challenges';
  static const String challengeDetail = '/challenges/:id';
  static const String challengeQuiz = '/challenges/:id/quiz';
  static const String challengeFastest = '/challenges/:id/fastest';
  static const String challengeQuestionOfDay = '/challenges/:id/question-of-day';
  static const String challengeResult = '/challenges/:id/result';
  static const String myChallenges = '/my-challenges';
  static const String challengeResultById = '/challenge-result/:id';

  // Listener Statements
  static const String statements = '/statements';

  // Profile
  static const String profile = '/profile';
  static const String profileCompletion = '/profile/complete';
  static const String accountInformation = '/profile/account-information';
  static const String preferences = '/profile/preferences';
  static const String about = '/profile/about';
  static const String paymentHistory = '/profile/payment-history';
  static const String subscriptions = '/profile/subscriptions';
  static const String studioCredits = '/profile/studio-credits'; // VA1 (D7) money hub
  static const String supportChat = '/support-chat';

  // Calls
  static const String call = '/call';
  static const String callQueue = '/call/queue';
}
