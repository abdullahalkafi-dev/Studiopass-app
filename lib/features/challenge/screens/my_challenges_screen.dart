import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/challenge_controller.dart';
import 'challenge_result_screen.dart';
import 'package:studiopass/core/widgets/app_states.dart';

class MyChallengesScreen extends StatefulWidget {
  const MyChallengesScreen({super.key});

  @override
  State<MyChallengesScreen> createState() => _MyChallengesScreenState();
}

class _MyChallengesScreenState extends State<MyChallengesScreen> {
  final controller = Get.isRegistered<ChallengeController>()
      ? Get.find<ChallengeController>()
      : Get.put(ChallengeController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchMyParticipations(refresh: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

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
          'My Challenges',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Obx(() {
        if (controller.isLoadingMine.value && controller.myParticipations.isEmpty) {
          return AppSkeletons.cards();
        }

        if (controller.myParticipations.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => controller.fetchMyParticipations(refresh: true),
            color: AppColors.primary,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: 120.h),
                Center(
                  child: Column(
                    children: [
                      Icon(Icons.emoji_events_outlined,
                          size: 48.sp, color: colors.textSecondary),
                      SizedBox(height: 12.h),
                      Text(
                        'You haven\'t joined any challenges yet',
                        style: TextStyle(
                            color: colors.textSecondary, fontSize: 14.sp),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        'Join from a Challenges channel',
                        style: TextStyle(
                            color: colors.textSecondary, fontSize: 12.sp),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.fetchMyParticipations(refresh: true),
          color: AppColors.primary,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(16.w),
            itemCount: controller.myParticipations.length,
            itemBuilder: (context, index) {
              final item = controller.myParticipations[index];
              return _buildCard(item, colors);
            },
          ),
        );
      }),
    );
  }

  Widget _buildCard(Map<String, dynamic> item, AppColorScheme colors) {
    final challenge = (item['challenge'] as Map?) ?? {};
    final isWinner = item['isWinner'] == true;
    final status = (challenge['status'] ?? '').toString();
    final title = (challenge['title'] ?? 'Challenge').toString();
    final type = (challenge['type'] ?? '').toString();
    final score = item['score'] ?? 0;
    final disb = (item['disbursementStatus'] ?? '').toString();
    final challengeId =
        (challenge['id'] ?? challenge['_id'] ?? '').toString();

    final gold = Color(0xFFD4AF37);

    return GestureDetector(
      onTap: () {
        if (challengeId.isEmpty) return;
        Get.to(() => ChallengeResultScreen(challengeId: challengeId));
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: isWinner ? gold.withOpacity(0.08) : colors.surface,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: isWinner ? gold : colors.border,
            width: isWinner ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isWinner) ...[
                  Icon(Icons.emoji_events, color: gold, size: 18.sp),
                  SizedBox(width: 6.w),
                  Text(
                    'WON',
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFB8860B),
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(width: 8.w),
                ],
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      color: _statusColor(status),
                    ),
                  ),
                ),
                SizedBox(width: 6.w),
                if (type.isNotEmpty)
                  Text(
                    type.replaceAll('_', ' ').toUpperCase(),
                    style: TextStyle(
                        fontSize: 9.sp, color: colors.textSecondary),
                  ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              title,
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              'Score: $score${disb.isNotEmpty ? ' · Prize: ${disb.toUpperCase()}' : ''}',
              style: TextStyle(fontSize: 12.sp, color: colors.textSecondary),
            ),
            if (isWinner) ...[
              SizedBox(height: 8.h),
              Text(
                'Tap to view leaderboard & prize',
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFB8860B),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'active':
        return Colors.green;
      case 'scheduled':
        return AppColors.primary;
      case 'completed':
        return Colors.grey;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
