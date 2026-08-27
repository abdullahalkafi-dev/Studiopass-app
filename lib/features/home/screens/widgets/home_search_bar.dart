import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/shared_prefs.dart';
import '../../../notification/controllers/notification_controller.dart';

class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => Get.toNamed(AppRoutes.search),
            child: Container(
              height: 38.h,
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              decoration: BoxDecoration(
                color: colors.textOnPrimary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, color: colors.textOnPrimary, size: 20.sp),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: TextField(
                      enabled: false,
                      style: TextStyle(color: colors.textOnPrimary, fontSize: 14.sp),
                      decoration: InputDecoration(
                        hintText: 'Search..',
                        hintStyle: TextStyle(
                          color: colors.textOnPrimary.withOpacity(0.7),
                          fontSize: 14.sp,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: 10.w),
        GestureDetector(
          onTap: () {
            if (!SharedPrefs.isLoggedIn()) {
              Get.toNamed(AppRoutes.login);
            } else {
              Get.toNamed(AppRoutes.notifications);
            }
          },
          child: Container(
            width: 38.h,
            height: 38.h,
            decoration: BoxDecoration(
              color: colors.textOnPrimary.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(Icons.notifications, color: colors.textOnPrimary, size: 20.sp),
                Obx(() {
                  if (!Get.isRegistered<NotificationController>()) {
                    return const SizedBox.shrink();
                  }
                  final notifController = Get.find<NotificationController>();
                  if (notifController.unreadCount.value <= 0) {
                    return const SizedBox.shrink();
                  }

                  return Positioned(
                    top: 8.h,
                    right: 8.w,
                    child: Container(
                      width: 7.w,
                      height: 7.w,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

