import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';

import 'core/services/location_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/deep_link_router.dart';
import 'core/services/connectivity_service.dart';
import 'core/theme/app_theme.dart';
import 'core/routes/app_pages.dart';
import 'core/routes/app_routes.dart';
import 'core/services/shared_prefs.dart';
import 'core/controllers/theme_controller.dart';
import 'features/call/controllers/call_controller.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() {
  // Anything that escapes every try/catch (stream listeners, timers, plugin callbacks) ends up here.
  // It is logged instead of silently lost; this is also the single place to attach a crash reporter.
  runZonedGuarded(_bootstrap, (error, stack) {
    debugPrint('[Uncaught] $error\n$stack');
  });
}

Future<void> _bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Release builds must not write phone numbers, message text or tokens into the device log
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('[FlutterError] ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('[PlatformError] $error\n$stack');
    return true; // handled: do not crash the app for it
  };

  // A widget that fails to build shows a small message instead of a red/grey error screen
  if (kReleaseMode) {
    ErrorWidget.builder = (details) => const Material(
      color: Colors.transparent,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Something went wrong on this screen. Please go back and try again.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  await dotenv.load(fileName: ".env");
  // Must init before FCM handlers — cold-start taps read login state
  await SharedPrefs.init();

  // Firebase is optional — app works without it
  try {
    await Firebase.initializeApp();
    await NotificationService.initialize();

    // Show in-app toast for socket notifications when app is in foreground
    NotificationService.onNotificationToast = (title, body) {
      Get.snackbar(
        title,
        body,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.all(12),
      );
    };

    // Background / cold-start FCM taps → chat or support thread
    NotificationService.onNavigate = (route) async {
      await DeepLinkRouter.openRoute(route);
    };
  } catch (e) {
    debugPrint('Firebase init skipped: $e');
  }

  Get.put(LocationService());
  Get.put(ThemeController());
  Get.put(ConnectivityService());
  Get.put(CallController(), permanent: true);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // VA1 responsive sizing. The client designs for a 400-wide phone. Sizes scale with the
    // screen width (small phones a bit smaller, Pro Max / Ultra a bit larger), but the scale is
    // capped so tablets and foldables don't get giant controls; on wide screens the app is shown
    // as a centred column (see _wideLayout) like the client's own web preview.
    return LayoutBuilder(
      builder: (context, box) {
        final screen = Size(box.maxWidth, box.maxHeight);
        final content = AppLayout.contentWidth(screen.width);
        final scale = (content / AppLayout.designWidth).clamp(0.85, 1.12);
        return ScreenUtilInit(
          designSize: Size(screen.width / scale, screen.height / scale),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, child) {
            final themeController = Get.find<ThemeController>();
            return Obx(
              () => GetMaterialApp(
                // VA1: clear status bar over the light page, dark icons in light mode (was a grey scrim)
                builder: (context, child) {
                  final dark = Theme.of(context).brightness == Brightness.dark;
                  return AnnotatedRegion<SystemUiOverlayStyle>(
                    value:
                        (dark
                                ? SystemUiOverlayStyle.light
                                : SystemUiOverlayStyle.dark)
                            .copyWith(statusBarColor: Colors.transparent),
                    child: AppLayout.wrap(
                      context,
                      child ?? const SizedBox.shrink(),
                    ),
                  );
                },
                title: 'StudioPass',
                debugShowCheckedModeBanner: false,

                // Theme configuration
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeController.themeMode.value,

                // Routing configuration using AppPages
                initialRoute: AppRoutes.splash,
                getPages: AppPages.pages,
              ),
            );
          },
        );
      },
    );
  }
}

/// VA1: phone-first layout rules shared by the whole app.
class AppLayout {
  /// The width the client design is drawn for
  static const double designWidth = 400;

  /// Screens at least this wide (tablets, unfolded foldables, landscape) show a centred column
  static const double wideFrom = 700;

  /// Width of that centred column
  static const double columnWidth = 600;

  static double contentWidth(double screenWidth) =>
      screenWidth >= wideFrom ? columnWidth : screenWidth;

  /// On wide screens: centre the app in a phone-like column over a soft backdrop.
  static Widget wrap(BuildContext context, Widget child) {
    final mq = MediaQuery.of(context);
    if (mq.size.width < wideFrom) return child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.36, -0.1),
          radius: 1.2,
          colors: dark
              ? const [Color(0xFF101418), Color(0xFF050708)]
              : const [Color(0xFFC4EEFF), Color(0xFFE8EFF9)],
        ),
      ),
      child: Center(
        child: ClipRect(
          child: SizedBox(
            width: columnWidth,
            child: MediaQuery(
              data: mq.copyWith(size: Size(columnWidth, mq.size.height)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
