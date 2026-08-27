import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/challenge_controller.dart';

class ChallengeResultScreen extends StatelessWidget {
  final String challengeId;

  const ChallengeResultScreen({super.key, required this.challengeId});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final controller = Get.find<ChallengeController>();

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Get.back(),
          child: Icon(Icons.arrow_back, color: colors.textPrimary, size: 22.sp),
        ),
        centerTitle: true,
        title: Text(
          'Results',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: controller.fetchChallengeResult(challengeId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return Center(
              child: Text(
                'Could not load results',
                style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
              ),
            );
          }

          final data = snapshot.data!;
          final challenge = data['challenge'];
          final participation = data['participation'];
          final leaderboard = data['leaderboard'] as List? ?? [];

          return SingleChildScrollView(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Score Card
                if (participation != null) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(20.w),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.emoji_events, color: Colors.white, size: 48.sp),
                        SizedBox(height: 12.h),
                        Text(
                          '${participation['score']}',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 48.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Your Score',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 14.sp,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          '${participation['correctAnswers']} correct answers',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24.h),
                ],

                // Reward
                if (challenge['rewardText'] != null && challenge['rewardText'].toString().isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(14.w),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: Colors.amber.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.card_giftcard, color: Colors.amber[700], size: 20.sp),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(
                            challenge['rewardText'],
                            style: TextStyle(
                              fontSize: 13.sp,
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24.h),
                ],

                // Leaderboard
                Text(
                  'Leaderboard',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
                SizedBox(height: 12.h),

                if (leaderboard.isEmpty)
                  Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.h),
                      child: Text(
                        'No participants yet',
                        style: TextStyle(color: colors.textSecondary, fontSize: 13.sp),
                      ),
                    ),
                  )
                else
                  ...leaderboard.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final entry_ = entry.value;
                    final user = entry_['user'];
                    final isTop3 = idx < 3;

                    return Container(
                      margin: EdgeInsets.only(bottom: 8.h),
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: isTop3
                            ? AppColors.primary.withOpacity(0.05)
                            : colors.surface,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: isTop3
                              ? AppColors.primary.withOpacity(0.2)
                              : colors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 28.w,
                            height: 28.w,
                            decoration: BoxDecoration(
                              color: idx == 0
                                  ? Colors.amber
                                  : idx == 1
                                      ? Colors.grey[400]
                                      : idx == 2
                                          ? Colors.brown[300]
                                          : colors.border,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '${idx + 1}',
                                style: TextStyle(
                                  color: idx < 3 ? Colors.white : colors.textSecondary,
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Text(
                              user?['fullName'] ?? 'Anonymous',
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w500,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '${entry_['score']} pts',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}
