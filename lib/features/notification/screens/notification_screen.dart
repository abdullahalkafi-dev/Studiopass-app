import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/services/deep_link_router.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/pill_tabs.dart';
import 'package:studiopass/core/widgets/va_background.dart';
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

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(
          'Notifications',
          style: TextStyle(
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          Obx(() {
            if (controller.notifications.isEmpty) return const SizedBox.shrink();
            final hasUnread = controller.unreadCount.value > 0 ||
                controller.notifications.any((n) => !n.isRead);
            if (!hasUnread) return const SizedBox.shrink();

            return TextButton(
              onPressed: () => controller.markAllAsRead(),
              child: Text(
                'Mark all read',
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: colors.accentText,
                ),
              ),
            );
          }),
        ],
      ),
      body: VaBackground(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 4.h),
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
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: EdgeInsets.all(20.r),
                        decoration: BoxDecoration(
                          color: colors.textSecondary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.notifications_none_rounded,
                          size: 48.sp,
                          color: colors.textSecondary,
                        ),
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        'No notifications yet',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        "You'll see your updates and alerts here.",
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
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
                Center(
                  child: Text(
                    "You're all caught up",
                    style: TextStyle(fontSize: 15.sp, color: colors.textSecondary),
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
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              itemCount: shown.length + (controller.isLoadingMore.value ? 1 : 0),
              separatorBuilder: (_, index) => SizedBox(height: 10.h),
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          controller.markAsRead(notification.id);
          DeepLinkRouter.openFromData(notification.data);
        },
        borderRadius: BorderRadius.circular(19.r),
        child: Container(
          padding: EdgeInsets.all(14.r),
          decoration: BoxDecoration(
            // VA1: white row card; unread ones are lightly tinted blue
            color: isUnread ? colors.chip : colors.cardBackground,
            borderRadius: BorderRadius.circular(19.r),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon Badge
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: _getIconBackgroundColor(notification.type, colors),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getIconData(notification.type),
                  color: _getIconColor(notification.type, colors),
                  size: 20.sp,
                ),
              ),
              SizedBox(width: 12.w),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: isUnread
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        if (isUnread) ...[
                          SizedBox(width: 6.w),
                          Container(
                            width: 8.w,
                            height: 8.w,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      notification.body,
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: isUnread
                            ? colors.textPrimary.withOpacity(0.9)
                            : colors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      _formatTimeAgo(notification.createdAt),
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: colors.textSecondary.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIconData(String type) {
    switch (type) {
      case 'announcement':
        return Icons.campaign_rounded;
      case 'reply':
        return Icons.chat_bubble_rounded;
      case 'system':
      default:
        return Icons.notifications_active_rounded;
    }
  }

  Color _getIconBackgroundColor(String type, AppColorScheme colors) {
    switch (type) {
      case 'announcement':
        return Colors.orange.withOpacity(0.15);
      case 'reply':
        return Colors.blue.withOpacity(0.15);
      case 'system':
      default:
        return AppColors.primary.withOpacity(0.15);
    }
  }

  Color _getIconColor(String type, AppColorScheme colors) {
    switch (type) {
      case 'announcement':
        return Colors.orange.shade700;
      case 'reply':
        return Colors.blue.shade700;
      case 'system':
      default:
        return AppColors.primary;
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }
}
