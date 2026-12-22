import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import '../controllers/call_history_controller.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/pill_tabs.dart';
import 'package:studiopass/core/widgets/va_background.dart';

class CallListScreen extends GetView<CallHistoryController> {
  const CallListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    // Ensure controller is registered
    final historyController = Get.isRegistered<CallHistoryController>()
        ? Get.find<CallHistoryController>()
        : Get.put(CallHistoryController());

    return Scaffold(
      backgroundColor: Colors.transparent, // VA1: MainScreen paints the page background
      body: VaBackground(
        child: SafeArea(
        child: Column(
          children: [
            // ─── Header ──────────────────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 8.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Calls',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  IconButton(
                    onPressed: () => historyController.fetchCalls(refresh: true),
                    icon: Icon(
                      Icons.refresh_rounded,
                      color: colors.textSecondary,
                      size: 22.r,
                    ),
                    tooltip: 'Refresh Call History',
                  ),
                ],
              ),
            ),

            // ─── VA1 pill tabs (All / Connected / No answer) ─────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 2.h, 16.w, 8.h),
              child: Obx(() => PillTabs(
                    labels: const ['All', 'Connected', 'No answer'],
                    selected: historyController.selectedFilter.value.index,
                    onChanged: (i) => historyController.setFilter(CallFilter.values[i]),
                    counts: [0, 0, historyController.missedCount],
                  )),
            ),

            // ─── Call History List (Swipeable Pages: All / Missed) ────────────────
            Expanded(
              child: PageView(
                controller: historyController.pageController,
                onPageChanged: (page) => historyController.onPageChanged(page),
                children: [
                  _buildCallsPageView(
                    context,
                    CallFilter.all,
                    colors,
                    historyController,
                  ),
                  _buildCallsPageView(
                    context,
                    CallFilter.connected,
                    colors,
                    historyController,
                  ),
                  _buildCallsPageView(
                    context,
                    CallFilter.missed,
                    colors,
                    historyController,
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

  Widget _buildCallsPageView(
    BuildContext context,
    CallFilter filter,
    dynamic colors,
    CallHistoryController historyController,
  ) {
    return Obx(() {
      if (historyController.isLoading.value && historyController.calls.isEmpty) {
        return AppSkeletons.conversationList();
      }

      if (historyController.errorMessage.value.isNotEmpty &&
          historyController.calls.isEmpty) {
        return Center(
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline_rounded,
                    size: 48.r, color: colors.textSecondary),
                SizedBox(height: 12.h),
                Text(
                  historyController.errorMessage.value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(height: 16.h),
                ElevatedButton.icon(
                  onPressed: () => historyController.fetchCalls(refresh: true),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      final displayCalls = historyController.getCallsForFilter(filter);

      if (displayCalls.isEmpty) {
        final isMissedFilter = filter == CallFilter.missed;
        final isConnectedFilter = filter == CallFilter.connected;
        return RefreshIndicator(
          onRefresh: () => historyController.fetchCalls(refresh: true),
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
                        shape: BoxShape.circle,
                        color: colors.cardBackground,
                      ),
                      child: Icon(
                        isMissedFilter
                            ? Icons.phone_missed_rounded
                            : Icons.phone_outlined,
                        size: 48.r,
                        color: colors.textSecondary.withValues(alpha: 0.6),
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      isMissedFilter
                          ? 'No unanswered calls'
                          : isConnectedFilter
                              ? 'No connected calls yet'
                              : 'No calls yet',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24.w),
                      child: Text(
                        isMissedFilter
                            ? 'Every call you made was answered'
                            : isConnectedFilter
                                ? 'Calls a studio answered will appear here'
                                : 'Call history with your favorite radio and TV stations will appear here',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 13.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: () => historyController.fetchCalls(refresh: true),
        color: AppColors.primary,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 80.h),
          itemCount: displayCalls.length +
              (historyController.hasMore.value && filter == CallFilter.all ? 1 : 0),
          separatorBuilder: (context, index) => SizedBox(height: 10.h),
          itemBuilder: (context, index) {
            if (index == displayCalls.length) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 16.h),
                child: Center(
                  child: SizedBox(
                    width: 22.r,
                    height: 22.r,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.r,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              );
            }

            final call = displayCalls[index];
            return _buildCallRow(context, call, colors, historyController);
          },
        ),
      );
    });
  }

  // ─── Call Row ──────────────────────────────────────────────────────────────

  Widget _buildCallRow(
    BuildContext context,
    Map<String, dynamic> call,
    dynamic colors,
    CallHistoryController historyController,
  ) {
    final station = call['station'] as Map<String, dynamic>?;
    final stationName = station?['name'] ?? 'Studio Station';
    final rawLogo = station?['logo'] as String?;
    final logoUrl = rawLogo != null && rawLogo.isNotEmpty
        ? ProfileController.resolveAvatarUrl(rawLogo)
        : '';
    final status = (call['status'] ?? 'completed').toString().toLowerCase();
    final rawDuration = call['duration'];
    final durationStr = historyController.formatDuration(rawDuration);
    final timeStr = historyController.formatCallTime(call);

    final isConnected = status == 'answered' || status == 'completed';

    // VA1: blue arrow for connected calls, pink for unanswered ones (client design)
    final Color statusColor = isConnected ? colors.accentText : AppColors.live;

    // Under the name: how long it lasted, or what happened; the time sits on the right
    final String subtitle = switch (status) {
      'answered' || 'completed' => durationStr.isNotEmpty ? durationStr : 'Connected',
      'missed' => 'No answer',
      'rejected' => 'Declined',
      'cancelled' => 'Cancelled',
      _ => durationStr,
    };
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showCallDetailsSheet(context, call, colors, historyController),
      child: Container(
        padding: EdgeInsets.fromLTRB(12.w, 11.h, 10.w, 11.h),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(19.r),
          border: Border.all(color: colors.cardBorder),
          boxShadow: isDark
              ? null
              : const [BoxShadow(color: Color(0x0D0D4769), blurRadius: 18, offset: Offset(0, 5))],
        ),
        child: Row(
          children: [
            Container(
              width: 50.r,
              height: 50.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.inputBackground,
              ),
              child: ClipOval(
                child: logoUrl.isNotEmpty
                    ? AppNetworkImage(url: logoUrl, fit: BoxFit.cover, fallback: _buildAvatarFallback(stationName, colors))
                    : _buildAvatarFallback(stationName, colors),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          stationName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (station?['isActive'] == true) ...[
                        SizedBox(width: 4.w),
                        Icon(Icons.verified, color: AppColors.primary, size: 16.r),
                      ],
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Icon(Icons.call_made_rounded, size: 15.r, color: statusColor),
                      SizedBox(width: 5.w),
                      Expanded(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 13.5.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: 6.w),
            Text(
              timeStr,
              style: TextStyle(color: colors.textSecondary, fontSize: 12.5.sp),
            ),
            SizedBox(width: 8.w),
            // Call again
            GestureDetector(
              onTap: () => historyController.recallStation(call),
              child: Container(
                width: 42.r,
                height: 42.r,
                decoration: BoxDecoration(shape: BoxShape.circle, color: colors.chip),
                child: Icon(Icons.phone_outlined, color: colors.accentText, size: 21.r, semanticLabel: 'Call $stationName'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarFallback(String stationName, dynamic colors) {
    final initials = stationName.trim().isNotEmpty
        ? stationName.trim().substring(0, 1).toUpperCase()
        : 'S';
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          color: AppColors.primary,
          fontSize: 18.sp,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ─── Call Details Bottom Sheet Modal ───────────────────────────────────────

  void _showCallDetailsSheet(
    BuildContext context,
    Map<String, dynamic> call,
    dynamic colors,
    CallHistoryController historyController,
  ) {
    final station = call['station'] as Map<String, dynamic>?;
    final stationName = station?['name'] ?? 'Studio Station';
    final rawLogo = station?['logo'] as String?;
    final logoUrl = rawLogo != null && rawLogo.isNotEmpty
        ? ProfileController.resolveAvatarUrl(rawLogo)
        : '';
    final show = call['show'] as Map<String, dynamic>?;
    final showName = show?['name'] ?? 'Live Broadcast';
    final handledBy = call['handledBy'] as Map<String, dynamic>?;
    final presenterName = handledBy?['fullName'] as String?;
    final status = (call['status'] ?? 'completed').toString().toLowerCase();
    final rawDuration = call['duration'];
    final durationStr = historyController.formatDuration(rawDuration);
    final timeStr = historyController.formatCallTime(call);
    final creditsUsed = call['creditsUsed'] ?? 0;
    final isActive = station?['isActive'] == true;

    final isConnected = status == 'answered' || status == 'completed';

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 28.h),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          border: Border.all(color: colors.border.withValues(alpha: 0.5)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 36.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: colors.textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 20.h),

            // Station Avatar
            Container(
              width: 68.r,
              height: 68.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: ClipOval(
                child: logoUrl.isNotEmpty
                    ? AppNetworkImage(url: logoUrl, fit: BoxFit.cover, fallback: _buildAvatarFallback(stationName, colors))
                    : _buildAvatarFallback(stationName, colors),
              ),
            ),
            SizedBox(height: 12.h),

            // Station Name
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    stationName,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isActive) ...[
                  SizedBox(width: 6.w),
                  Icon(
                    Icons.verified,
                    color: AppColors.primary,
                    size: 18.sp,
                  ),
                ],
              ],
            ),
            SizedBox(height: 4.h),
            Text(
              showName,
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 13.sp,
                fontWeight: FontWeight.w500,
              ),
            ),

            SizedBox(height: 20.h),

            // Metadata Card
            Container(
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: colors.border.withValues(alpha: 0.4)),
              ),
              child: Column(
                children: [
                  _buildDetailRow('Status', isConnected ? 'Connected' : status.capitalizeFirst ?? status, colors,
                      valueColor: isConnected ? const Color(0xFF25D366) : const Color(0xFFFF3B30)),
                  Divider(color: colors.border.withValues(alpha: 0.3), height: 16.h),
                  _buildDetailRow('Date & Time', timeStr, colors),
                  if (durationStr.isNotEmpty) ...[
                    Divider(color: colors.border.withValues(alpha: 0.3), height: 16.h),
                    _buildDetailRow('Duration', durationStr, colors),
                  ],
                  if (presenterName != null && presenterName.isNotEmpty) ...[
                    Divider(color: colors.border.withValues(alpha: 0.3), height: 16.h),
                    _buildDetailRow('Presenter', presenterName, colors),
                  ],
                  Divider(color: colors.border.withValues(alpha: 0.3), height: 16.h),
                  _buildDetailRow(
                    'Studio Credits',
                    isConnected ? '$creditsUsed Studio Credit deducted' : 'Studio Credit refunded',
                    colors,
                    valueColor: isConnected ? colors.textPrimary : const Color(0xFF25D366),
                  ),
                ],
              ),
            ),

            SizedBox(height: 22.h),

            // Action: Redial Call Button
            SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton.icon(
                onPressed: () {
                  Get.back();
                  historyController.recallStation(call);
                },
                icon: const Icon(Icons.phone, size: 18),
                label: Text(
                  'Call $stationName',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildDetailRow(String label, String value, dynamic colors, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: colors.textSecondary,
            fontSize: 13.sp,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? colors.textPrimary,
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
