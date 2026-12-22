import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../controllers/main_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../chat/controllers/chat_controller.dart';

/// VA1 bottom navigation: flat bar with a thin top line; the active tab has a tinted pill behind
/// its icon, a short orange-pink bar on top and a blue label. Chats shows an unread badge.
class CustomBottomNavBar extends GetView<MainController> {
  const CustomBottomNavBar({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.navBackground,
        border: Border(top: BorderSide(color: colors.cardBorder, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70.h,
          child: Obx(
            () => Row(
              children: [
                _buildNavItem(context, 0, 'Home', 'assets/svgs/bottom_navs/home_icon.svg'),
                _buildNavItem(context, 1, 'Chats', 'assets/svgs/bottom_navs/chat_icon.svg',
                    badge: _unreadChats()),
                _buildNavItem(context, 2, 'Status', 'assets/svgs/bottom_navs/status_icon.svg'),
                _buildNavItem(context, 3, 'Calls', 'assets/svgs/bottom_navs/call_icon.svg'),
                _buildNavItem(context, 4, 'More', 'assets/svgs/bottom_navs/more_icon.svg'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Number of chats with unread replies (from the chat list already loaded in the app).
  /// Does not create the chat controller: the badge appears once chats have been loaded.
  int _unreadChats() {
    if (!Get.isRegistered<ChatController>() || Get.isPrepared<ChatController>()) return 0;
    return Get.find<ChatController>().conversations.where((c) => c.unreadCount > 0).length;
  }

  Widget _buildNavItem(BuildContext context, int index, String label, String iconPath, {int badge = 0}) {
    final colors = AppColorScheme.of(context);
    final isSelected = controller.selectedIndex.value == index;
    final tint = isSelected ? colors.accentText : colors.textSecondary;

    return Expanded(
      child: GestureDetector(
        onTap: () => controller.changeTabIndex(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            // Active marker on top
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isSelected ? 26.w : 0,
              height: 3.h,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFF911D), Color(0xFFFF316C)]),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 6.h),
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 54.w,
                  height: 32.h,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected ? colors.chip : Colors.transparent,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: SvgPicture.asset(
                    iconPath,
                    colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
                    width: 22.w,
                    height: 22.h,
                  ),
                ),
                if (badge > 0)
                  Positioned(
                    top: -4.h,
                    right: 4.w,
                    child: Container(
                      constraints: BoxConstraints(minWidth: 18.r),
                      height: 18.r,
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.live,
                        borderRadius: BorderRadius.circular(9.r),
                        border: Border.all(color: colors.navBackground, width: 1.5),
                      ),
                      child: Text(
                        badge > 99 ? '99+' : '$badge',
                        style: TextStyle(color: Colors.white, fontSize: 10.sp, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 3.h),
            Text(
              label,
              style: TextStyle(
                color: tint,
                fontSize: 12.sp,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
