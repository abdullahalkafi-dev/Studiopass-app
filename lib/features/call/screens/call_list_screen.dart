import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import '../controllers/call_history_controller.dart';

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
      backgroundColor: colors.background,
      body: SafeArea(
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
                      fontSize: 22.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.3,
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

            // ─── WhatsApp Filter Tabs (All / Missed) ──────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
              child: Obx(() {
                final currentFilter = historyController.selectedFilter.value;
                final allCount = historyController.calls.length;
                final missedCount = historyController.missedCount;

                return Row(
                  children: [
                    _buildFilterChip(
                      label: 'All',
                      count: allCount,
                      isSelected: currentFilter == CallFilter.all,
                      colors: colors,
                      onTap: () => historyController.setFilter(CallFilter.all),
                    ),
                    SizedBox(width: 8.w),
                    _buildFilterChip(
                      label: 'Missed',
                      count: missedCount,
                      isSelected: currentFilter == CallFilter.missed,
                      colors: colors,
                      onTap: () => historyController.setFilter(CallFilter.missed),
                    ),
                  ],
                );
              }),
            ),

            Divider(color: colors.border.withValues(alpha: 0.5), height: 12.h),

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
        return Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        );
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
                      isMissedFilter ? 'No missed calls' : 'No calls yet',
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
                            ? 'You have not missed any station calls'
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
          separatorBuilder: (context, index) => Divider(
            color: colors.border.withValues(alpha: 0.35),
            height: 1.h,
            indent: 60.w,
          ),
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

  // ─── Filter Chip ───────────────────────────────────────────────────────────

  Widget _buildFilterChip({
    required String label,
    required int count,
    required bool isSelected,
    required dynamic colors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.18)
              : colors.cardBackground,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : colors.border.withValues(alpha: 0.6),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.primary : colors.textSecondary,
                fontSize: 13.sp,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
            if (count > 0) ...[
              SizedBox(width: 5.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary
                      : colors.textSecondary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: isSelected ? Colors.white : colors.textSecondary,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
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
    final isMissed = status == 'missed' || status == 'rejected' || status == 'cancelled';

    final Color statusColor = isConnected
        ? const Color(0xFF25D366) // WhatsApp Green
        : const Color(0xFFFF3B30); // iOS / WhatsApp Red

    final String statusLabel = switch (status) {
      'answered' || 'completed' => '',
      'missed' => 'Missed · ',
      'rejected' => 'Declined · ',
      'cancelled' => 'Cancelled · ',
      _ => '',
    };

    return InkWell(
      onTap: () => _showCallDetailsSheet(context, call, colors, historyController),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        child: Row(
          children: [
            // ─── Station Avatar ──────────────────────────────────────────────
            Container(
              width: 48.r,
              height: 48.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.cardBackground,
                border: Border.all(
                  color: colors.border.withValues(alpha: 0.6),
                  width: 1,
                ),
              ),
              child: ClipOval(
                child: logoUrl.isNotEmpty
                    ? Image.network(
                        logoUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildAvatarFallback(stationName, colors),
                      )
                    : _buildAvatarFallback(stationName, colors),
              ),
            ),

            SizedBox(width: 12.w),

            // ─── Station Info & Status ───────────────────────────────────────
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
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (station?['isActive'] == true) ...[
                        SizedBox(width: 4.w),
                        Icon(
                          Icons.verified,
                          color: AppColors.primary,
                          size: 16.r,
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 3.h),
                  Row(
                    children: [
                      // Outgoing Arrow Icon (↗)
                      Icon(
                        Icons.call_made_rounded,
                        size: 14.r,
                        color: statusColor,
                      ),
                      SizedBox(width: 4.w),
                      Expanded(
                        child: Text(
                          '$statusLabel$timeStr${durationStr.isNotEmpty ? ' · $durationStr' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isMissed && statusLabel.isNotEmpty
                                ? statusColor
                                : colors.textSecondary,
                            fontSize: 12.5.sp,
                            fontWeight: isMissed && statusLabel.isNotEmpty
                                ? FontWeight.w500
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            SizedBox(width: 8.w),

            // ─── Direct Audio Call Redial Button ─────────────────────────────
            IconButton(
              onPressed: () => historyController.recallStation(call),
              icon: Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.1),
                ),
                child: Icon(
                  Icons.phone_rounded,
                  color: AppColors.primary,
                  size: 19.r,
                ),
              ),
              tooltip: 'Call $stationName',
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
                    ? Image.network(
                        logoUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildAvatarFallback(stationName, colors),
                      )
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
                    'Credits',
                    isConnected ? '$creditsUsed credit deducted' : 'Credit refunded',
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
