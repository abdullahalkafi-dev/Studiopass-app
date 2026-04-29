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
  ];
}
