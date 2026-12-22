import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import '../controllers/call_history_controller.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/pill_tabs.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/features/profile/widgets/va_rows.dart';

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
            // ─── Header: Space Grotesk title + round glass refresh (client "+" slot) ──
            Padding(
              padding: EdgeInsets.fromLTRB(19.w, 10.h, 19.w, 13.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Calls',
                      style: TextStyle(
                        fontFamily: AppFonts.display,
                        color: colors.textPrimary,
                        fontSize: 28.sp,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                  VaRoundButton(
                    icon: LucideIcons.refreshCw,
                    label: 'Refresh call history',
                    onTap: () => historyController.fetchCalls(refresh: true),
                  ),
                ],
              ),
            ),

            // ─── VA1 pill tabs (All / Connected / No answer) ─────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(19.w, 0, 19.w, 6.h),
              child: Obx(() => PillTabs(
                    labels: const ['All', 'Connected', 'No answer'],
                    selected: historyController.selectedFilter.value.index,
                    onChanged: (i) => historyController.setFilter(CallFilter.values[i]),
                    counts: [0, 0, historyController.missedCount],
                    pageController: historyController.pageController,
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
          child: VaEmptyState(
            icon: LucideIcons.phoneOff,
            title: 'Could not load calls',
            message: historyController.errorMessage.value,
            action: VaTextPill('Retry', onTap: () => historyController.fetchCalls(refresh: true)),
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
                child: VaEmptyState(
                  icon: isMissedFilter ? LucideIcons.phoneMissed : LucideIcons.phone,
                  title: isMissedFilter
                      ? 'No unanswered calls'
                      : isConnectedFilter
                          ? 'No connected calls yet'
                          : 'No calls yet',
                  message: isMissedFilter
                      ? 'Every call you made was answered'
                      : isConnectedFilter
                          ? 'Calls a studio answered will appear here'
                          : 'Call history with your favorite radio and TV stations will appear here',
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
          padding: EdgeInsets.fromLTRB(19.w, 6.h, 19.w, 80.h),
          itemCount: displayCalls.length +
              (historyController.hasMore.value && filter == CallFilter.all ? 1 : 0),
          separatorBuilder: (context, index) => SizedBox(height: 8.h),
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

    // VA1: blue arrow for connected calls, pink for unanswered ones (client design)
    final Color statusColor = status == 'missed' || status == 'rejected' ? AppColors.live : colors.accentText;

    // Under the name: how long it lasted ("3 min 42 sec"), or what happened
    final spoken = _spokenDuration(rawDuration);
    final String subtitle = switch (status) {
      'answered' || 'completed' => spoken.isNotEmpty ? spoken : 'Connected',
      'missed' => 'No answer',
      'rejected' => 'Declined',
      'cancelled' => 'Cancelled',
      _ => spoken.isNotEmpty ? spoken : durationStr,
    };
    final shortTime = _shortTime(timeStr);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showCallDetailsSheet(context, call, colors, historyController),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 11.h),
        decoration: vaGlass(context, radius: 18.r),
        child: Row(
          children: [
            Container(
              width: 46.r,
              height: 46.r,
              decoration: vaIconTile(context),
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
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      if (station?['isActive'] == true) ...[
                        SizedBox(width: 6.w),
                        Icon(Icons.verified, color: const Color(0xFF009FEB), size: 16.r),
                      ],
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Icon(LucideIcons.arrowUpRight, size: 15.r, color: statusColor),
                      SizedBox(width: 7.w),
                      Expanded(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colors.textSecondary, fontSize: 15.sp),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              shortTime,
              style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
            ),
            SizedBox(width: 12.w),
            // Call again
            GestureDetector(
              onTap: () => historyController.recallStation(call),
              child: Container(
                width: 36.r,
                height: 36.r,
                decoration: vaIconTile(context),
                child: Icon(LucideIcons.phone, color: colors.accentText, size: 19.r, semanticLabel: 'Call $stationName'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "3 min 42 sec" / "48 sec" (client wording) from the call length in seconds
  String _spokenDuration(dynamic rawSeconds) {
    if (rawSeconds is! num) return '';
    final seconds = rawSeconds.toInt();
    if (seconds <= 0) return '';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m == 0) return '$s sec';
    return s == 0 ? '$m min' : '$m min $s sec';
  }

  /// Row time like the client: today = "9:40 AM", yesterday = "Yesterday", older = "05 Dec".
  /// The details sheet still shows the full date and time.
  String _shortTime(String full) {
    if (full.startsWith('Today, ')) return full.substring(7);
    if (full.startsWith('Yesterday')) return 'Yesterday';
    final comma = full.indexOf(',');
    return comma > 0 ? full.substring(0, comma) : full;
  }

  Widget _buildAvatarFallback(String stationName, dynamic colors) {
    final initials = stationName.trim().isNotEmpty
        ? stationName.trim().substring(0, 1).toUpperCase()
        : 'S';
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          color: colors.accentText,
          fontSize: 18.sp,
          fontWeight: FontWeight.w600,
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
                      fontFamily: AppFonts.display,
                      color: colors.textPrimary,
                      fontSize: 19.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isActive) ...[
                  SizedBox(width: 6.w),
                  Icon(
                    Icons.verified,
                    color: const Color(0xFF009FEB),
                    size: 18.r,
                  ),
                ],
              ],
            ),
            SizedBox(height: 4.h),
            Text(
              showName,
              style: TextStyle(
                color: colors.accentText,
                fontSize: 14.sp,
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
                icon: Icon(LucideIcons.phone, size: 18.r),
                label: Text(
                  'Call $stationName',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: const Color(0xFF021320),
                  shape: const StadiumBorder(),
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
