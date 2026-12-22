import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:get/get.dart';
import '../controllers/main_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../chat/controllers/chat_controller.dart';
import '../../../core/widgets/va_background.dart';

/// VA1 bottom navigation: a frosted glass bar (the page glow shows through) with the client's thin
/// line icons; the active tab has a tinted pill behind its icon, a short orange-pink bar on top and
/// a blue label. Chats shows an unread badge.
class CustomBottomNavBar extends GetView<MainController> {
  const CustomBottomNavBar({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final glass = vaGlass(context, radius: 0, shadow: false);

    return Container(
      decoration: dark
          ? const BoxDecoration(
              color: Color(0xF7101417),
              border: Border(top: BorderSide(color: Color(0xFF2B3035))),
            )
          : BoxDecoration(
              gradient: glass.gradient,
              border: const Border(top: BorderSide(color: Colors.white)),
              boxShadow: const [BoxShadow(color: Color(0x0C13355C), blurRadius: 18, offset: Offset(0, -4))],
            ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70.h,
          child: Obx(
            () => Row(
              children: [
                _buildNavItem(context, 0, 'Home', LucideIcons.house),
                _buildNavItem(context, 1, 'Chats', LucideIcons.messagesSquare, badge: _unreadChats()),
                _buildNavItem(context, 2, 'Status', LucideIcons.circleDashed),
                _buildNavItem(context, 3, 'Calls', LucideIcons.phone),
                _buildNavItem(context, 4, 'More', LucideIcons.menu),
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

  Widget _buildNavItem(BuildContext context, int index, String label, IconData icon, {int badge = 0}) {
    final colors = AppColorScheme.of(context);
    final isSelected = controller.selectedIndex.value == index;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = isSelected ? colors.accentText : (dark ? const Color(0xFFBEC8CE) : const Color(0xFF51667A));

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
                gradient: AppColors.fireGradient,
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
                    color: isSelected ? (dark ? const Color(0xFF183744) : const Color(0xFFDEF3FF)) : Colors.transparent,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Icon(icon, color: tint, size: 22.r),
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
                        border: Border.all(color: dark ? const Color(0xFF101417) : Colors.white, width: 1.5),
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
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
