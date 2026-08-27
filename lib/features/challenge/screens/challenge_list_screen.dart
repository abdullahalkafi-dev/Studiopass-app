import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/challenge_controller.dart';
import 'quiz_challenge_screen.dart';
import 'fastest_answer_screen.dart';
import 'question_of_day_screen.dart';
import 'challenge_result_screen.dart';

class ChallengeListScreen extends StatelessWidget {
  final String stationId;
  final String stationName;

  const ChallengeListScreen({
    super.key,
    required this.stationId,
    required this.stationName,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final controller = Get.put(ChallengeController());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchChallenges(stationId);
    });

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
          'Challenges',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.challenges.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.emoji_events_outlined, size: 48.sp, color: colors.textSecondary),
                SizedBox(height: 12.h),
                Text(
                  'No active challenges',
                  style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.all(16.w),
          itemCount: controller.challenges.length,
          itemBuilder: (context, index) {
            final challenge = controller.challenges[index];
            return _buildChallengeCard(challenge, colors, controller);
          },
        );
      }),
    );
  }

  Widget _buildChallengeCard(dynamic challenge, AppColorScheme colors, ChallengeController controller) {
    return GestureDetector(
      onTap: () {
        if (challenge.isActive) {
          // Route based on challenge type
          switch (challenge.type) {
            case 'quiz':
              Get.to(() => QuizChallengeScreen(challengeId: challenge.id));
              break;
            case 'fastest_answer':
              Get.to(() => FastestAnswerScreen(challengeId: challenge.id));
              break;
            case 'question_of_day':
              Get.to(() => QuestionOfDayScreen(challengeId: challenge.id));
              break;
            default:
              Get.to(() => QuizChallengeScreen(challengeId: challenge.id));
          }
        } else {
          Get.to(() => ChallengeResultScreen(challengeId: challenge.id));
        }
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: challenge.isActive
                ? AppColors.primary.withOpacity(0.3)
                : colors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: challenge.isActive
                        ? Colors.green.withOpacity(0.1)
                        : Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    challenge.isActive ? 'ACTIVE' : 'COMPLETED',
                    style: TextStyle(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      color: challenge.isActive ? Colors.green[700] : Colors.grey[600],
                    ),
                  ),
                ),
                SizedBox(width: 6.w),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    challenge.typeLabel,
                    style: TextStyle(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Text(
              challenge.title,
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              challenge.description,
              style: TextStyle(
                fontSize: 12.sp,
                color: colors.textSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 6.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6.r),
                border: Border.all(color: Colors.amber.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.emoji_events_outlined, size: 13.sp, color: Colors.amber[800]),
                  SizedBox(width: 4.w),
                  Text(
                    'Prize: ${challenge.prizeDisplay}',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber[900],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 10.h),
            Row(
              children: [
                Icon(Icons.people_outline, size: 14, color: colors.textSecondary),
                SizedBox(width: 4.w),
                Text(
                  '${challenge.totalParticipants} participants',
                  style: TextStyle(fontSize: 11.sp, color: colors.textSecondary),
                ),
                const Spacer(),
                if (challenge.isActive)
                  Text(
                    'Tap to participate',
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  Text(
                    'View results',
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
