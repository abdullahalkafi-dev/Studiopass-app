import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/va_background.dart';

/// VA1: full-width frosted search pill (the bell moved to the header row, as in the client design)
class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.search),
      child: Container(
        height: 48.h,
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        decoration: vaGlass(context, radius: 18.r),
        child: Row(
          children: [
            Icon(Icons.search_rounded, color: colors.textSecondary, size: 22.sp),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                'Search stations or shows',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.textSecondary, fontSize: 15.sp),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
