import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/app_routes.dart';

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
              height: 45.h,
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              decoration: BoxDecoration(
                color: colors.textOnPrimary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(15.r),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, color: colors.textOnPrimary, size: 28.sp),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: TextField(
                      enabled: false,
                      style: TextStyle(color: colors.textOnPrimary, fontSize: 16.sp),
                      decoration: InputDecoration(
                        hintText: 'Search..',
                        hintStyle: TextStyle(
                          color: colors.textOnPrimary.withOpacity(0.7),
                          fontSize: 16.sp,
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
        SizedBox(width: 12.w),
        Container(
          width: 45.h,
          height: 45.h,
          decoration: BoxDecoration(
            color: colors.textOnPrimary.withOpacity(0.2),
            borderRadius: BorderRadius.circular(15.r),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.notifications, color: colors.textOnPrimary, size: 28.sp),
              Positioned(
                top: 15.h,
                right: 15.w,
                child: Container(
                  width: 8.w,
                  height: 8.w,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
