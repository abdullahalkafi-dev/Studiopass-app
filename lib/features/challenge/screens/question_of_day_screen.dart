import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/challenge_controller.dart';
import 'challenge_result_screen.dart';

class QuestionOfDayScreen extends StatefulWidget {
  final String challengeId;

  const QuestionOfDayScreen({super.key, required this.challengeId});

  @override
  State<QuestionOfDayScreen> createState() => _QuestionOfDayScreenState();
}

class _QuestionOfDayScreenState extends State<QuestionOfDayScreen> {
  final controller = Get.put(ChallengeController());
  bool _hasSubmitted = false;

  @override
  void initState() {
    super.initState();
    controller.fetchChallengeById(widget.challengeId);
  }

  Future<void> _submitChallenge() async {
    if (_hasSubmitted) return;
    _hasSubmitted = true;
    final result = await controller.submitChallenge(widget.challengeId, 0);
    if (result != null && mounted) {
      Get.off(() => ChallengeResultScreen(challengeId: widget.challengeId));
    }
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
          'Question of the Day',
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

        final challenge = controller.currentChallenge.value;
        if (challenge == null || challenge.questions.isEmpty) {
          return const Center(child: Text('Challenge not found'));
        }

        final question = challenge.questions.first;

        return Padding(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info banner
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Row(
                  children: [
                    Icon(Icons.wb_sunny_outlined, color: Colors.blue, size: 20.sp),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        'One question per day. Take your time to think!',
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: Colors.blue[800],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24.h),

              // Question
              Text(
                question.text,
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              SizedBox(height: 8.h),

              // Reward text
              if (challenge.rewardText.isNotEmpty) ...[
                Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.card_giftcard, color: Colors.amber[700], size: 16.sp),
                      SizedBox(width: 6.w),
                      Expanded(
                        child: Text(
                          challenge.rewardText,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 24.h),

              // Options
              Expanded(
                child: ListView.builder(
                  itemCount: question.options.length,
                  itemBuilder: (context, index) {
                    final isSelected = controller.selectedAnswers[0] == index;
                    return GestureDetector(
                      onTap: () {
                        controller.selectAnswer(0, index);
                      },
                      child: Container(
                        margin: EdgeInsets.only(bottom: 12.h),
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withOpacity(0.1)
                              : colors.surface,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: isSelected ? AppColors.primary : colors.border,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Text(
                          question.options[index].label,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            color: isSelected ? AppColors.primary : colors.textPrimary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Submit button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: controller.selectedAnswers.isEmpty ? null : _submitChallenge,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    'Submit Answer',
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
