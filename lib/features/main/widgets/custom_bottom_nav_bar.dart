import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../controllers/main_controller.dart';
import '../../../../core/theme/app_colors.dart';

class CustomBottomNavBar extends GetView<MainController> {
  const CustomBottomNavBar({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Container(
      height: 90.h,
      decoration: BoxDecoration(
        color: colors.navBackground,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30.r),
          topRight: Radius.circular(30.r),
        ),
        boxShadow: [
          BoxShadow(
            color: colors.divider,
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Obx(
        () => Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(context, 0, 'Home', 'assets/svgs/bottom_navs/home_icon.svg'),
            _buildNavItem(context, 1, 'Chat', 'assets/svgs/bottom_navs/chat_icon.svg'),
            _buildNavItem(context, 2, 'Status', 'assets/svgs/bottom_navs/status_icon.svg'),
            _buildNavItem(context, 3, 'Call', 'assets/svgs/bottom_navs/call_icon.svg'),
            _buildNavItem(context, 4, 'More', 'assets/svgs/bottom_navs/more_icon.svg'),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, int index, String label, String iconPath) {
    final colors = AppColorScheme.of(context);
    bool isSelected = controller.selectedIndex.value == index;

    return GestureDetector(
      onTap: () => controller.changeTabIndex(index),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 65.w,
        padding: EdgeInsets.symmetric(vertical: 8.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.navSelectedBg.withOpacity(0.3) : Colors.transparent,
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              iconPath,
              colorFilter: ColorFilter.mode(
                isSelected ? AppColors.primary : colors.textSecondary,
                BlendMode.srcIn,
              ),
              width: 24.w,
              height: 24.h,
            ),
            SizedBox(height: 4.h),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.primary : colors.textSecondary,
                fontSize: 12.sp,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
