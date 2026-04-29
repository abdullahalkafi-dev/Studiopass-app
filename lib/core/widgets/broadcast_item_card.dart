import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_colors.dart';
import '../models/broadcast_model.dart';

class BroadcastItemCard extends StatelessWidget {
  final BroadcastModel broadcast;
  final VoidCallback? onTap;
  final String? actionText;
  final bool forceCover;
  final bool showTypeBadge;

  const BroadcastItemCard({
    super.key,
    required this.broadcast,
    this.onTap,
    this.actionText,
    this.forceCover = false,
    this.showTypeBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    bool isStation = broadcast.type == 'radio' || broadcast.type == 'tv';
    bool useCover =
        forceCover ||
        broadcast.type == 'tv' ||
        broadcast.type == 'channel' ||
        broadcast.type == 'radio';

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
            // Logo/Image Container
            Container(
              width: 84.w,
              height: 84.w,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15.r),
              ),
              clipBehavior: Clip.antiAlias,
              padding: EdgeInsets.all(useCover ? 0 : 10.w),
              child: Image.network(
                broadcast.logo,
                fit: useCover ? BoxFit.cover : BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.broken_image, color: Colors.grey),
              ),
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
                          broadcast.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (broadcast.isVerified) ...[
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
                            broadcast.type.toUpperCase(),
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
                    isStation && broadcast.type == 'radio'
                        ? 'ON AIR: ${broadcast.category.isNotEmpty ? broadcast.category.first : broadcast.type}'
                        : broadcast.category.isNotEmpty
                        ? broadcast.category.first
                        : broadcast.type,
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
            // Favorites/Stats Section
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.favorite_border,
                  color: AppColors.unselectedTab.withOpacity(0.5),
                  size: 32.sp,
                ),
                SizedBox(height: 4.h),
                Text(
                  _formatCount(broadcast.followersCount),
                  style: TextStyle(
                    color: AppColors.unselectedTab,
                    fontSize: 13.sp,
                  ),
                ),
              ],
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
