import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/challenge_controller.dart';
import 'challenge_result_screen.dart';

/// Multi-question QoD: step through all questions, explicit Submit at the end.
class QuestionOfDayScreen extends StatefulWidget {
  final String challengeId;

  const QuestionOfDayScreen({super.key, required this.challengeId});

  @override
  State<QuestionOfDayScreen> createState() => _QuestionOfDayScreenState();
}

class _QuestionOfDayScreenState extends State<QuestionOfDayScreen> {
  final controller = Get.put(ChallengeController());
  int currentQuestionIndex = 0;
  bool _hasSubmitted = false;
  bool _isSubmitting = false;

  bool get _isPaid {
    final c = controller.currentChallenge.value;
    return c != null && c.billingMode == 'credits' && c.creditCost > 0;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadChallenge();
    });
  }

  Future<void> _loadChallenge() async {
    await controller.fetchChallengeById(widget.challengeId);
    final challenge = controller.currentChallenge.value;
    if (challenge != null) {
      if (!challenge.isActive) {
        if (mounted) {
          Get.snackbar('Challenge Ended', 'This challenge is no longer active.',
              snackPosition: SnackPosition.BOTTOM);
          Get.back();
        }
        return;
      }
    }
  }

  Future<void> _submitChallenge() async {
    if (_hasSubmitted || _isSubmitting) return;

    if (!controller.answersCoverAllQuestions()) {
      Get.snackbar(
        'Almost there',
        'Please answer every question before submitting.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    _hasSubmitted = true;

    final result = await controller.submitChallenge(widget.challengeId, 0);

    if (!mounted) return;

    if (result != null) {
      controller.clearPlayProgress();
      Get.off(() => ChallengeResultScreen(challengeId: widget.challengeId));
    } else {
      final errorMsg = controller.lastError.isNotEmpty
          ? controller.lastError
          : 'Failed to submit. You may have already participated.';
      Get.snackbar('Error', errorMsg, snackPosition: SnackPosition.BOTTOM);
      if (errorMsg.toLowerCase().contains('already participated')) {
        controller.clearPlayProgress();
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            Get.off(() => ChallengeResultScreen(challengeId: widget.challengeId));
          }
        });
      } else {
        _hasSubmitted = false;
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          backgroundColor: colors.background,
          elevation: 0,
          leading: GestureDetector(
            onTap: _confirmLeave,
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

          final question = challenge.questions[currentQuestionIndex];
          final instructions = challenge.instructions;
          final total = challenge.questions.length;
          final isLast = currentQuestionIndex >= total - 1;
          final answeredCount = controller.selectedAnswers.length;

          return Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.wb_sunny_outlined, color: AppColorScheme.of(context).accentText, size: 20.sp),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          total > 1
                              ? 'Answer all $total questions, then submit.'
                              : 'One question. Take your time to think!',
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: AppColorScheme.of(context).accentText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (instructions != null && instructions.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      instructions,
                      style: TextStyle(fontSize: 12.sp, color: colors.textPrimary),
                    ),
                  ),
                ],
                if (_isPaid)
                  Padding(
                    padding: EdgeInsets.only(top: 8.h),
                    child: Text(
                      'Entry: ${challenge.creditCost} credits · charged on submit',
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.orange[800],
                      ),
                    ),
                  ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Text(
                      'Question ${currentQuestionIndex + 1} of $total',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: colors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Answered $answeredCount / $total',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                LinearProgressIndicator(
                  value: (currentQuestionIndex + 1) / total,
                  backgroundColor: colors.border,
                  color: AppColors.primary,
                  minHeight: 4.h,
                  borderRadius: BorderRadius.circular(2.r),
                ),
                SizedBox(height: 16.h),
                Text(
                  question.text,
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
                if (challenge.rewardText.isNotEmpty) ...[
                  SizedBox(height: 8.h),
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
                            style: TextStyle(fontSize: 12.sp, color: colors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                SizedBox(height: 16.h),
                Expanded(
                  child: ListView.builder(
                    itemCount: question.options.length,
                    itemBuilder: (context, index) {
                      final isSelected =
                          controller.selectedAnswers[currentQuestionIndex] == index;
                      return GestureDetector(
                        onTap: () {
                          controller.selectAnswer(currentQuestionIndex, index);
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
                Row(
                  children: [
                    if (currentQuestionIndex > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => currentQuestionIndex--),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            side: BorderSide(color: colors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            textStyle: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Previous'),
                        ),
                      ),
                    if (currentQuestionIndex > 0) SizedBox(width: 10.w),
                    Expanded(
                      child: isLast
                          ? ElevatedButton(
                              onPressed: (controller.answersCoverAllQuestions() &&
                                      !_isSubmitting)
                                  ? _submitChallenge
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: colors.border,
                                disabledForegroundColor: colors.textSecondary,
                                elevation: 0,
                                padding: EdgeInsets.symmetric(vertical: 14.h),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              child: _isSubmitting
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      'Submit answers',
                                      style: TextStyle(
                                        fontSize: 15.sp,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            )
                          : ElevatedButton(
                              onPressed: controller.selectedAnswers
                                      .containsKey(currentQuestionIndex)
                                  ? () => setState(() => currentQuestionIndex++)
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: colors.border,
                                disabledForegroundColor: colors.textSecondary,
                                elevation: 0,
                                padding: EdgeInsets.symmetric(vertical: 14.h),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              child: Text(
                                'Next',
                                style: TextStyle(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Future<void> _confirmLeave() async {
    final challenge = controller.currentChallenge.value;
    final paid = _isPaid;
    final cost = challenge?.creditCost ?? 0;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave Challenge?'),
        content: Text(
          paid
              ? 'Your answers will be lost. Studio Credits are not charged until you submit. Entry cost: $cost Studio Credit${cost == 1 ? '' : 's'}.'
              : 'Your progress will be lost. Are you sure?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              controller.clearPlayProgress();
              Get.back();
            },
            child: const Text('Leave', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
