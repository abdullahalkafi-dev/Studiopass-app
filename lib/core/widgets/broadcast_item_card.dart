import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme/app_colors.dart';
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
    final logoUrl = ProfileController.resolveAvatarUrl(station.logo);
    final handleMainTap = onMessageTap ?? onTap;
    final handleDetailsTap = onDetailsTap ?? onTap;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: handleMainTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: colors.border.withValues(alpha: 0.6), width: 0.8),
        ),
        child: Row(
          children: [
            // Logo Container
            Container(
              width: 54.w,
              height: 54.w,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10.r),
              ),
              clipBehavior: Clip.antiAlias,
              child: logoUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: logoUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: (54.w * MediaQuery.of(context).devicePixelRatio).round(),
                      placeholder: (context, url) => Container(
                        color: colors.border.withValues(alpha: 0.3),
                        child: Icon(Icons.radio, color: colors.textSecondary, size: 24.w),
                      ),
                      errorWidget: (context, url, error) =>
                          Icon(Icons.broken_image, color: colors.textSecondary),
                    )
                  : Icon(Icons.radio, color: colors.textSecondary, size: 28.w),
            ),
            SizedBox(width: 10.w),
            // Info Section
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          station.name,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 15.sp,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (station.isActive) ...[
                        SizedBox(width: 4.w),
                        Icon(
                          Icons.verified,
                          color: AppColors.primary,
                          size: 14.sp,
                        ),
                      ],
                      if (station.hasActiveChallenge) ...[
                        SizedBox(width: 4.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 4.w,
                            vertical: 1.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4.r),
                            border: Border.all(
                              color: Colors.amber,
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.emoji_events, size: 9.sp, color: Colors.amber[800]),
                              SizedBox(width: 2.w),
                              Text(
                                'LIVE',
                                style: TextStyle(
                                  color: Colors.amber[900],
                                  fontSize: 7.5.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (showTypeBadge) ...[
                        const Spacer(),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 1.5.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6.r),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.4),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            station.category.toUpperCase(),
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 9.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (station.category != 'channel' &&
                      station.category != 'channels' &&
                      station.isLive &&
                      station.currentShowName != null &&
                      station.currentShowName!.isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Text(
                      'ON AIR: ${station.currentShowName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                  SizedBox(height: 5.h),
                  // Action Buttons Row
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Action Button (Message / Vote / Challenges)
                      GestureDetector(
                        onTap: handleMainTap,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 9.w,
                            vertical: 3.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            border: Border.all(
                              color: AppColors.primary,
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: () {
                            final label = _getActionLabel();
                            final iconData = _getActionIcon(label);
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  label,
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 11.5.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(width: 4.w),
                                Icon(
                                  iconData,
                                  color: AppColors.primary,
                                  size: 13.sp,
                                ),
                              ],
                            );
                          }(),
                        ),
                      ),
                      if (handleDetailsTap != null) ...[
                        SizedBox(width: 6.w),
                        // Details / Open Profile Button (matching reference image)
                        GestureDetector(
                          onTap: handleDetailsTap,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              border: Border.all(
                                color: AppColors.primary,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Icon(
                              Icons.open_in_new_rounded,
                              size: 14.sp,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Follow/Stats Section with Animation
            GestureDetector(
              onTap: onFollowTap,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, animation) {
                        return ScaleTransition(
                          scale: animation,
                          child: child,
                        );
                      },
                      child: Icon(
                        station.isFollowing
                            ? Icons.favorite
                            : Icons.favorite_border,
                        key: ValueKey<bool>(station.isFollowing),
                        color: station.isFollowing
                            ? Colors.redAccent
                            : colors.textSecondary,
                        size: 20.sp,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      style: TextStyle(
                        color: station.isFollowing
                            ? Colors.redAccent
                            : colors.textSecondary,
                        fontSize: 10.5.sp,
                        fontWeight: station.isFollowing
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                      child: Text(_formatCount(station.followersCount)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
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

  String _formatCount(int count) {
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return count.toString();
  }
}
