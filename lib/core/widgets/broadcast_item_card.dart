import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_colors.dart';
import '../models/station_model.dart';

class BroadcastItemCard extends StatelessWidget {
  final StationModel station;
  final VoidCallback? onTap;
  final VoidCallback? onFollowTap;
  final String? actionText;
  final bool showTypeBadge;

  const BroadcastItemCard({
    super.key,
    required this.station,
    this.onTap,
    this.onFollowTap,
    this.actionText,
    this.showTypeBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(8.w),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(15.r),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Row(
          children: [
            // Logo Container
            Container(
              width: 84.w,
              height: 84.w,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15.r),
              ),
              clipBehavior: Clip.antiAlias,
              padding: EdgeInsets.all(10.w),
              child: station.logo != null && station.logo!.isNotEmpty
                  ? Image.network(
                      station.logo!,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.broken_image, color: Colors.grey),
                    )
                  : Icon(Icons.radio, color: Colors.grey[400], size: 40.w),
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
                            color: Colors.white,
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
                          color: const Color(0xFF00B2FF),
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
                      color: AppColors.unselectedTab,
                      fontSize: 12.sp,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  // Action Button
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF003D5B).withOpacity(0.2),
                      border: Border.all(
                        color: const Color(0xFF00B2FF),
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
                            color: Colors.white,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Icon(
                          actionText == 'Vote'
                              ? Icons.how_to_vote_outlined
                              : Icons.chat_bubble_outline,
                          color: const Color(0xFF00B2FF),
                          size: 16.sp,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Follow/Stats Section with Animation
            GestureDetector(
              onTap: onFollowTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                padding: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  color: station.isFollowing
                      ? Colors.redAccent.withOpacity(0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12.r),
                ),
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
                            : AppColors.unselectedTab.withOpacity(0.5),
                        size: 32.sp,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      style: TextStyle(
                        color: station.isFollowing
                            ? Colors.redAccent
                            : AppColors.unselectedTab,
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
