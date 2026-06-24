import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_colors.dart';
import '../models/station_model.dart';
import '../../features/profile/controllers/profile_controller.dart';

class BroadcastItemCard extends StatelessWidget {
  final StationModel station;
  final VoidCallback? onTap;
  final VoidCallback? onFollowTap;
  final VoidCallback? onMessageTap;
  final String? actionText;
  final bool showTypeBadge;

  const BroadcastItemCard({
    super.key,
    required this.station,
    this.onTap,
    this.onFollowTap,
    this.onMessageTap,
    this.actionText,
    this.showTypeBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final logoUrl = ProfileController.resolveAvatarUrl(station.logo);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(8.w),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(15.r),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            // Logo Container
            Container(
              width: 84.w,
              height: 84.w,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(15.r),
              ),
              clipBehavior: Clip.antiAlias,
              padding: EdgeInsets.all(10.w),
              child: logoUrl.isNotEmpty
                  ? Image.network(
                      logoUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          Icon(Icons.broken_image, color: colors.textSecondary),
                    )
                  : Icon(Icons.radio, color: colors.textSecondary, size: 40.w),
            ),
            SizedBox(width: 16.w),
            // Info Section
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          station.name,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (station.isVerified) ...[
                        SizedBox(width: 6.w),
                        Icon(
                          Icons.verified,
                          color: AppColors.primary,
                          size: 18.sp,
                        ),
                      ],
                      if (showTypeBadge) ...[
                        const Spacer(),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8.r),
                            border: Border.all(
                              color: AppColors.primary.withOpacity(0.5),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            station.category.toUpperCase(),
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 10.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    station.category == 'radio'
                        ? 'ON AIR: ${station.category}'
                        : station.category,
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 12.sp,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  // Action Button
                  GestureDetector(
                    onTap: onMessageTap,
                    child: AbsorbPointer(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          border: Border.all(
                            color: AppColors.primary,
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              actionText ?? 'Message',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 13.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 6.w),
                            Icon(
                              actionText == 'Vote'
                                  ? Icons.how_to_vote_outlined
                                  : Icons.chat_bubble_outline,
                              color: AppColors.primary,
                              size: 16.sp,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Follow/Stats Section with Animation
            GestureDetector(
              onTap: onFollowTap,
              child: Padding(
                padding: EdgeInsets.all(8.w),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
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
                        size: 32.sp,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      style: TextStyle(
                        color: station.isFollowing
                            ? Colors.redAccent
                            : colors.textSecondary,
                        fontSize: 13.sp,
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

  String _formatCount(int count) {
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return count.toString();
  }
}
