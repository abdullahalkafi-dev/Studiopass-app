import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme/app_colors.dart';
import 'package:get/get.dart';
import '../utils/station_status_link.dart';
import '../models/station_model.dart';
import '../../features/profile/controllers/profile_controller.dart';

class BroadcastItemCard extends StatelessWidget {
  final StationModel station;
  final VoidCallback? onTap;
  final VoidCallback? onFollowTap;
  final VoidCallback? onMessageTap;
  final VoidCallback? onDetailsTap;
  final String? actionText;
  final bool showTypeBadge;

  const BroadcastItemCard({
    super.key,
    required this.station,
    this.onTap,
    this.onFollowTap,
    this.onMessageTap,
    this.onDetailsTap,
    this.actionText,
    this.showTypeBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final handleMainTap = onMessageTap ?? onTap;
    final handleDetailsTap = onDetailsTap ?? onTap;
    final actionLabel = _getActionLabel();

    // VA1 (D5): tap row = open chat (or vote / challenges for channels); tap name = details;
    // tap logo = the station's status when it has one, otherwise details.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: handleMainTap,
      child: Container(
        padding: EdgeInsets.fromLTRB(12.w, 11.h, 10.w, 11.h),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(19.r),
          border: Border.all(color: colors.cardBorder, width: 1),
          boxShadow: isDark
              ? null
              : const [BoxShadow(color: Color(0x0D0D4769), blurRadius: 18, offset: Offset(0, 5))],
        ),
        child: Row(
          children: [
            _StationLogo(
              station: station,
              onFallbackTap: handleDetailsTap,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: handleDetailsTap,
                          child: Text(
                            station.name,
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (station.isActive) ...[
                        SizedBox(width: 5.w),
                        Icon(Icons.verified, color: AppColors.primary, size: 15.sp),
                      ],
                      if (station.hasActiveChallenge) ...[
                        SizedBox(width: 5.w),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.emoji_events, size: 10.sp, color: Colors.amber[800]),
                              SizedBox(width: 2.w),
                              Text(
                                'LIVE',
                                style: TextStyle(
                                  color: Colors.amber[900],
                                  fontSize: 8.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      if (showTypeBadge) ...[
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
                          decoration: BoxDecoration(
                            color: colors.chip,
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            station.category.toUpperCase(),
                            style: TextStyle(
                              color: colors.chipText,
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                      ],
                      Expanded(child: _subtitle(colors)),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: 6.w),
            // Follow (heart) with the compact follower count under it (D4)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onFollowTap,
              child: SizedBox(
                width: 40.w,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: Icon(
                        station.isFollowing ? Icons.favorite : Icons.favorite_border,
                        key: ValueKey<bool>(station.isFollowing),
                        color: station.isFollowing ? AppColors.live : colors.textPrimary.withValues(alpha: 0.75),
                        size: 24.sp,
                      ),
                    ),
                    if (station.followersCount > 0) ...[
                      SizedBox(height: 1.h),
                      Text(
                        formatCompactCount(station.followersCount),
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SizedBox(width: 6.w),
            // Action tile: same action as tapping the row (chat, or vote / challenges)
            GestureDetector(
              onTap: handleMainTap,
              child: Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: colors.chip,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Icon(
                  _getActionIcon(actionLabel),
                  color: colors.textPrimary,
                  size: 22.sp,
                  semanticLabel: actionLabel,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Live: blue level icon and the show name (client design). Off air: grey "Off air".
  /// Channels show their type instead.
  Widget _subtitle(AppColorScheme colors) {
    if (station.category == 'channel' || station.category == 'channels') {
      final text = station.channelType == 'polls'
          ? 'Polls'
          : station.channelType == 'challenges'
              ? 'Challenges'
              : 'Channel';
      return Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: colors.textSecondary, fontSize: 13.sp),
      );
    }
    final live = station.isLive;
    final name = station.currentShowName;
    return Row(
      children: [
        if (live) ...[
          Icon(Icons.graphic_eq_rounded, color: AppColors.primary, size: 16.sp),
          SizedBox(width: 4.w),
        ],
        Flexible(
          child: Text(
            live ? (name != null && name.isNotEmpty ? name : 'Live now') : 'Off air',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 13.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  String _getActionLabel() {
    if (actionText != null && actionText!.isNotEmpty) {
      return actionText!;
    }
    if (station.category == 'channel') {
      if (station.channelType == 'polls') return 'Vote';
      if (station.channelType == 'challenges') return 'Challenges';
    }
    return 'Message';
  }

  IconData _getActionIcon(String label) {
    if (label == 'Vote') {
      return Icons.how_to_vote_outlined;
    } else if (label == 'Challenges') {
      return Icons.emoji_events_outlined;
    }
    return Icons.chat_bubble_outline;
  }
}

/// D4: compact follower count, e.g. 950, 1.3K, 12K, 2.4M
String formatCompactCount(int count) {
  String trim(double v) {
    final t = v >= 10 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    return t.endsWith('.0') ? t.substring(0, t.length - 2) : t;
  }
  if (count >= 1000000) return '${trim(count / 1000000)}M';
  if (count >= 1000) return '${trim(count / 1000)}K';
  return count.toString();
}

/// Station logo in a circle. With an active status it gets a ring (colour = not yet seen,
/// grey = seen) and a tap opens the status; without one a tap opens the details.
class _StationLogo extends StatelessWidget {
  final StationModel station;
  final VoidCallback? onFallbackTap;

  const _StationLogo({required this.station, this.onFallbackTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final logoUrl = ProfileController.resolveAvatarUrl(station.logo);
    final size = 56.w;

    Widget logo = Container(
      decoration: BoxDecoration(shape: BoxShape.circle, color: colors.inputBackground),
      clipBehavior: Clip.antiAlias,
      child: logoUrl.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: logoUrl,
              fit: BoxFit.cover,
              memCacheWidth: (size * MediaQuery.of(context).devicePixelRatio).round(),
              placeholder: (context, url) => Icon(Icons.radio, color: colors.textSecondary, size: 24.w),
              errorWidget: (context, url, error) => Icon(Icons.broken_image, color: colors.textSecondary),
            )
          : Icon(Icons.radio, color: colors.textSecondary, size: 26.w),
    );

    return Obx(() {
      final statuses = StationStatusLink.find(station.id);
      final hasStatus = statuses != null;
      final unseen = statuses?.hasUnviewed ?? false;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (hasStatus && StationStatusLink.open(station.id)) return;
          onFallbackTap?.call();
        },
        child: Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(hasStatus ? 2.5.w : 1),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: hasStatus && unseen
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFF911D), Color(0xFFFF316C)],
                  )
                : null,
            color: hasStatus && !unseen ? colors.textSecondary.withValues(alpha: 0.35) : (hasStatus ? null : colors.cardBorder),
          ),
          child: Container(
            padding: EdgeInsets.all(hasStatus ? 2.w : 0),
            decoration: BoxDecoration(shape: BoxShape.circle, color: colors.cardBackground),
            child: logo,
          ),
        ),
      );
    });
  }
}
