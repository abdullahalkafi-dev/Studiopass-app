import 'package:flutter/material.dart';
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

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
    // Initialize ScreenUtil for responsive UI
    return ScreenUtilInit(
      designSize: const Size(375, 812), // Standard iPhone design size
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        final themeController = Get.find<ThemeController>();
        return Obx(() => GetMaterialApp(
          title: 'StudioPass',
          debugShowCheckedModeBanner: false,

          // Theme configuration
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeController.themeMode.value,

          // Routing configuration using AppPages
          initialRoute: AppRoutes.splash,
          getPages: AppPages.pages,
        ));
      },
    );
  }
}
