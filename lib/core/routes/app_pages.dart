import 'package:get/get.dart';
import 'app_routes.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/home/bindings/home_binding.dart';
import '../../features/auth/splash/screens/splash_screen.dart';
import '../../features/auth/splash/bindings/splash_binding.dart';
import '../../features/auth/onboarding/screens/onboarding_screen.dart';
import '../../features/auth/onboarding/bindings/onboarding_binding.dart';
import '../../features/auth/login/screens/login_screen.dart';
import '../../features/auth/login/bindings/login_binding.dart';
import '../../features/auth/otp/screens/otp_screen.dart';
import '../../features/auth/otp/bindings/otp_binding.dart';
import '../../features/main/screens/main_screen.dart';
import '../../features/main/bindings/main_binding.dart';
import '../../features/search/screens/search_screen.dart';
import '../../features/search/bindings/search_binding.dart';
import '../../features/notification/screens/notification_screen.dart';
import '../../features/notification/bindings/notification_binding.dart';
import '../../features/station/screens/station_detail_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/screens/profile_completion_screen.dart';
import '../../features/profile/screens/account_information_screen.dart';
import '../../features/profile/screens/preferences_screen.dart';
import '../../features/profile/screens/about_screen.dart';
import '../../features/profile/screens/payment_history_screen.dart';
import '../../features/profile/screens/subscriptions_screen.dart';
import '../../features/profile/screens/studio_credits_screen.dart';
import '../../features/profile/bindings/profile_binding.dart';
import '../../features/support/screens/support_chat_screen.dart';
import '../../features/chat/screens/chat_conversation_screen.dart';
import '../../features/chat/bindings/chat_binding.dart';
import '../../features/poll/screens/poll_list_screen.dart';
import '../../features/statement/screens/statement_list_screen.dart';
import '../../features/call/screens/call_screen.dart';
import '../../features/call/screens/call_queue_screen.dart';
import '../../features/call/bindings/call_binding.dart';
import '../../features/challenge/screens/challenge_list_screen.dart';
import '../../features/challenge/bindings/challenge_binding.dart';
import '../../features/challenge/screens/quiz_challenge_screen.dart';
import '../../features/challenge/screens/fastest_answer_screen.dart';
import '../../features/challenge/screens/question_of_day_screen.dart';
import '../../features/challenge/screens/challenge_result_screen.dart';
import '../../features/challenge/screens/my_challenges_screen.dart';
import '../../features/channel_poll/screens/channel_poll_list_screen.dart';
import '../../features/channel_poll/bindings/channel_poll_binding.dart';
import '../../features/channel_poll/screens/category_detail_screen.dart';
import '../../features/channel_poll/screens/poll_result_screen.dart';

class AppPages {
  static final List<GetPage> pages = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashScreen(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingScreen(),
      binding: OnboardingBinding(),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginScreen(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: AppRoutes.otp,
      page: () => const OtpScreen(),
      binding: OtpBinding(),
    ),
    GetPage(
      name: AppRoutes.main,
      page: () => const MainScreen(),
      binding: MainBinding(),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeScreen(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: AppRoutes.search,
      page: () => const SearchScreen(),
      binding: SearchBinding(),
    ),
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationScreen(),
      binding: NotificationBinding(),
      transition: Transition.rightToLeft,
    ),
    // Station detail
    GetPage(
      name: AppRoutes.stationDetail,
      page: () => const StationDetailScreen(),
      transition: Transition.rightToLeft,
    ),
    // Chat
    GetPage(
      name: AppRoutes.chatConversation,
      page: () => const ChatConversationScreen(),
      binding: ChatBinding(),
      transition: Transition.rightToLeft,
    ),
    // Polls
    GetPage(
      name: AppRoutes.polls,
      page: () => const PollListScreen(),
      transition: Transition.rightToLeft,
    ),
    // Listener Statements
    GetPage(
      name: AppRoutes.statements,
      page: () => const StatementListScreen(),
      transition: Transition.rightToLeft,
    ),
    // Profile routes
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileScreen(),
      binding: ProfileBinding(),
      transition: Transition.rightToLeft,
    ),
    // Hard gate — name + image required before Main/Home
    GetPage(
      name: AppRoutes.profileCompletion,
      page: () => const ProfileCompletionScreen(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: AppRoutes.accountInformation,
      page: () => const AccountInformationScreen(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.preferences,
      page: () => const PreferencesScreen(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.about,
      page: () => const AboutScreen(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.paymentHistory,
      page: () => const PaymentHistoryScreen(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.subscriptions,
      page: () => const SubscriptionsScreen(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.studioCredits,
      page: () => const StudioCreditsScreen(),
      transition: Transition.rightToLeft,
    ),
    // Calls
    GetPage(
      name: AppRoutes.call,
      page: () => const CallScreen(),
      binding: CallBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.callQueue,
      page: () => const CallQueueScreen(),
      binding: CallBinding(),
      transition: Transition.rightToLeft,
    ),
    // Channel Polls
    GetPage(
      name: AppRoutes.channelPolls,
      page: () => const ChannelPollListScreen(stationId: '', stationName: ''),
      binding: ChannelPollBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.channelPollDetail,
      page: () => CategoryDetailScreen(
        pollId: Get.parameters['id'] ?? '',
        pollTitle: Get.parameters['title'] ?? 'Poll Detail',
      ),
      binding: ChannelPollBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.channelPollResult,
      page: () => PollResultScreen(
        pollId: Get.parameters['id'] ?? '',
        pollTitle: Get.parameters['title'] ?? 'Poll Results',
      ),
      binding: ChannelPollBinding(),
      transition: Transition.rightToLeft,
    ),
    // Challenges
    GetPage(
      name: AppRoutes.challenges,
      page: () => const ChallengeListScreen(stationId: '', stationName: ''),
      binding: ChallengeBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.challengeDetail,
      page: () => QuizChallengeScreen(challengeId: Get.parameters['id'] ?? ''),
      binding: ChallengeBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.challengeQuiz,
      page: () => QuizChallengeScreen(challengeId: Get.parameters['id'] ?? ''),
      binding: ChallengeBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.challengeFastest,
      page: () => FastestAnswerScreen(challengeId: Get.parameters['id'] ?? ''),
      binding: ChallengeBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.challengeQuestionOfDay,
      page: () => QuestionOfDayScreen(challengeId: Get.parameters['id'] ?? ''),
      binding: ChallengeBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.challengeResult,
      page: () => ChallengeResultScreen(challengeId: Get.parameters['id'] ?? ''),
      binding: ChallengeBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.myChallenges,
      page: () => const MyChallengesScreen(),
      binding: ChallengeBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.challengeResultById,
      page: () => ChallengeResultScreen(challengeId: Get.parameters['id'] ?? ''),
      binding: ChallengeBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.supportChat,
      page: () => const SupportChatScreen(),
      transition: Transition.rightToLeft,
    ),
    // Support chat with explicit conversation (deep link)
    GetPage(
      name: '${AppRoutes.supportChat}/:conversationId',
      page: () => const SupportChatScreen(),
      transition: Transition.rightToLeft,
    ),
  ];
}
