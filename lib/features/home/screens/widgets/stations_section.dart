import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

class StationsSection extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> stations;

  const StationsSection({
    super.key,
    required this.title,
    required this.stations,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 8.h),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stations.length,
          separatorBuilder: (context, index) => SizedBox(height: 16.h),
          itemBuilder: (context, index) {
            final station = stations[index];
            return _buildStationCard(
              station['title'],
              station['subtitle'],
              station['likes'],
              station['logoBg'] ?? Colors.white,
              station['logoUrl'],
              station['actionText'] ?? 'Message',
              station['isPerson'] ?? false,
              station['isVerified'] ?? false,
            );
          },
        ),
      ],
    );
  }

  Widget _buildStationCard(
    String title,
    String subtitle,
    String likes,
    Color logoBg,
    String logoUrl,
    String actionText,
    bool isPerson,
    bool isVerified,
  ) {
    return Container(
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Container(
            width: 84.w,
            height: 84.w,
            decoration: BoxDecoration(
              color: logoBg,
              borderRadius: BorderRadius.circular(15.r),
            ),
            clipBehavior: Clip.antiAlias,
            padding: EdgeInsets.all(isPerson ? 0 : 10.w),
            child: Image.network(
              logoUrl,
              fit: isPerson ? BoxFit.cover : BoxFit.contain,
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isVerified) ...[
                      SizedBox(width: 6.w),
                      Icon(
                        Icons.verified,
                        color: const Color(0xFF00B2FF),
                        size: 18.sp,
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 4.h),
                Text(
                  isPerson ? subtitle : 'ON AIR: $subtitle',
                  style: TextStyle(
                    color: AppColors.unselectedTab,
                    fontSize: 12.sp,
                  ),
                ),
                SizedBox(height: 12.h),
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
                        actionText,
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
                likes,
                style: TextStyle(
                  color: AppColors.unselectedTab,
                  fontSize: 13.sp,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
