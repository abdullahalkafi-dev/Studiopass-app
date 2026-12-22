import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/va_background.dart';

/// VA1 client search field: glass rounded rectangle (radius 14, not a pill), ~44 high,
/// Lucide search icon and a 15 px muted placeholder. Opens the search page.
class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.search),
      child: Container(
        height: 45.h,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        decoration: vaGlass(context, radius: 14.r),
        child: Row(
          children: [
            Icon(LucideIcons.search, color: isDark ? const Color(0xFFC2CCD2) : colors.textSecondary, size: 19.sp),
            SizedBox(width: 11.w),
            Expanded(
              child: Text(
                'Search stations or shows',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark ? const Color(0xFFC2CCD2) : colors.textSecondary,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
