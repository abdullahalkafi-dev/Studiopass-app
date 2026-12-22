import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/services/deep_link_router.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/pill_tabs.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/features/profile/widgets/va_rows.dart';
import '../controllers/notification_controller.dart';
import '../models/notification_model.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  /// VA1 (D6): 0 = All, 1 = Unread (filters the notifications already loaded)
  int _tab = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = Get.isRegistered<NotificationController>()
          ? Get.find<NotificationController>()
          : Get.put(NotificationController());
      controller.ensureListLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final controller = Get.isRegistered<NotificationController>()
        ? Get.find<NotificationController>()
        : Get.put(NotificationController());

    // VA1: client header (back circle, left Space Grotesk title, "Mark all read" text action)
    return VaScaffold(
      appBar: vaInnerAppBar(
        context,
        title: 'Notifications',
        actions: [
          Obx(() {
            if (controller.notifications.isEmpty) return const SizedBox.shrink();
            final hasUnread = controller.unreadCount.value > 0 ||
                controller.notifications.any((n) => !n.isRead);
            if (!hasUnread) return const SizedBox.shrink();

            return Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => controller.markAllAsRead(),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 4.w),
                  child: Text(
                    'Mark all read',
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w500,
                      color: colors.accentText,
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(19.w, 2.h, 19.w, 4.h),
            child: Obx(() => PillTabs(
                  labels: const ['All', 'Unread'],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                  counts: [0, controller.notifications.where((n) => !n.isRead).length],
                )),
          ),
          Expanded(child: _buildBody(colors, controller)),
        ],
      ),
    );
  }

  Widget _buildBody(AppColorScheme colors, NotificationController controller) {
    return Obx(() {
        if (controller.isLoading.value && controller.notifications.isEmpty) {
          return AppSkeletons.rows();
        }

        // Failed and nothing to show: say so, with a way to try again (not "No notifications yet")
        if (controller.notifications.isEmpty && controller.loadError.value != null) {
          return ErrorState(
            message: controller.loadError.value!,
            onRetry: () => controller.fetchNotifications(isRefresh: true),
          );
        }

        if (controller.notifications.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => controller.fetchNotifications(isRefresh: true),
            color: AppColors.primary,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: 120.h),
                const Center(
                  child: VaEmptyState(
                    icon: LucideIcons.bell,
                    title: 'No notifications yet',
                    message: "You'll see your updates and alerts here.",
                  ),
                ),
              ],
            ),
          );
        }

        final shown = _tab == 1
            ? controller.notifications.where((n) => !n.isRead).toList()
            : controller.notifications.toList();

        if (shown.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => controller.fetchNotifications(isRefresh: true),
            color: AppColors.primary,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: 120.h),
                const Center(
                  child: VaEmptyState(
                    icon: LucideIcons.bellOff,
                    title: "You're all caught up",
                    message: 'New updates will show here.',
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.fetchNotifications(isRefresh: true),
          color: AppColors.primary,
          child: NotificationListener<ScrollNotification>(
            onNotification: (scroll) {
              // Near the end: fetch the next page of older notifications
              if (scroll.metrics.pixels >= scroll.metrics.maxScrollExtent - 200) {
                controller.loadMore();
              }
              return false;
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(19.w, 10.h, 19.w, 24.h),
              itemCount: shown.length + (controller.isLoadingMore.value ? 1 : 0),
              separatorBuilder: (_, index) => SizedBox(height: 9.h),
              itemBuilder: (context, index) {
                if (index == shown.length) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    child: const Center(
                      child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                  );
                }
                final notification = shown[index];
                return _buildNotificationItem(context, notification, colors, controller);
              },
            ),
          ),
        );
      });
  }

  Widget _buildNotificationItem(
    BuildContext context,
    NotificationModel notification,
    AppColorScheme colors,
    NotificationController controller,
  ) {
    final isUnread = !notification.isRead;
    final dark = Theme.of(context).brightness == Brightness.dark;

    // VA1: client notification row: glass card (radius 18), 42 icon circle, title 17 w500,
    // text 15 muted, time 13, small #00B4F5 dot on the right while unread
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        controller.markAsRead(notification.id);
        DeepLinkRouter.openFromData(notification.data);
      },
      child: Container(
        padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 13.h),
        decoration: vaGlass(context, radius: 18.r),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42.r,
              height: 42.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dark ? const Color(0xFF1B2024) : const Color(0xB3EAF2F8),
              ),
              child: Icon(_getIconData(notification), color: colors.accentText, size: 21.r),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.2,
                      color: colors.textPrimary,
                    ),
                  ),
                  if (notification.body.isNotEmpty) ...[
                    SizedBox(height: 3.h),
                    Text(
                      notification.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15.sp, color: colors.textSecondary, height: 1.3),
                    ),
                  ],
                  SizedBox(height: 6.h),
                  Text(
                    _formatTimeAgo(notification.createdAt),
                    style: TextStyle(fontSize: 13.sp, color: colors.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            SizedBox(width: 10.w),
            Padding(
              padding: EdgeInsets.only(top: 9.h),
              child: Container(
                width: 8.r,
                height: 8.r,
                decoration: BoxDecoration(
                  color: isUnread ? AppColors.primary : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Lucide line icon for what the notification is about
  IconData _getIconData(NotificationModel n) {
    final kind = n.data['kind']?.toString() ?? '';
    final dataType = n.data['type']?.toString() ?? '';
    final all = '${n.type} $kind $dataType';
    if (all.contains('challenge')) return LucideIcons.trophy;
    if (all.contains('poll')) return LucideIcons.audioLines;
    if (all.contains('credit') || all.contains('payment') || all.contains('wallet')) return LucideIcons.wallet;
    if (all.contains('call')) return LucideIcons.phone;
    if (all.contains('status')) return LucideIcons.circleDashed;
    if (n.type == 'reply' || all.contains('reply') || all.contains('message')) return LucideIcons.messageCircle;
    if (n.type == 'announcement') return LucideIcons.megaphone;
    return LucideIcons.bell;
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hr ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }
}
