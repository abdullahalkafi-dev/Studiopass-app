import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/challenge_controller.dart';
import 'challenge_result_screen.dart';

/// Multi-question quiz: select → Next; last question → Submit.
/// No auto-advance on tap (prevents accidental submit / wrong-question taps).
class QuizChallengeScreen extends StatefulWidget {
  final String challengeId;

  const QuizChallengeScreen({super.key, required this.challengeId});

  @override
  State<QuizChallengeScreen> createState() => _QuizChallengeScreenState();
}

class _QuizChallengeScreenState extends State<QuizChallengeScreen> {
  final controller = Get.put(ChallengeController());
  int currentQuestionIndex = 0;
  int? timeRemaining;
  Timer? _timer;
  int _elapsedSeconds = 0;
  Timer? _elapsedTimer;
  bool _isSubmitting = false;

  bool get _isPaid {
    final c = controller.currentChallenge.value;
    return c != null && c.billingMode == 'credits' && c.creditCost > 0;
  }

  bool get _isLast {
    final challenge = controller.currentChallenge.value;
    if (challenge == null || challenge.questions.isEmpty) return false;
    return currentQuestionIndex >= challenge.questions.length - 1;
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
    if (challenge != null && challenge.questions.isNotEmpty) {
      if (!challenge.isActive) {
        if (mounted) {
          Get.snackbar('Challenge Ended', 'This challenge is no longer active.',
              snackPosition: SnackPosition.BOTTOM);
          Get.back();
        }
        return;
      }
      _startTimerForCurrent();
      _startElapsedTimer();
    }
  }

  void _startElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _elapsedSeconds++;
    });
  }

  void _startTimerForCurrent() {
    final challenge = controller.currentChallenge.value;
    if (challenge == null) return;
    final q = challenge.questions[currentQuestionIndex];
    if (q.timeLimit != null) {
      _startTimer(q.timeLimit!);
    } else {
      timeRemaining = null;
      _timer?.cancel();
    }
  }

  void _startTimer(int seconds) {
    setState(() => timeRemaining = seconds);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (timeRemaining != null && timeRemaining! > 0) {
        setState(() => timeRemaining = timeRemaining! - 1);
      } else {
        timer.cancel();
        _onQuestionTimeUp();
      }
    });
  }

  void _onQuestionTimeUp() {
    final challenge = controller.currentChallenge.value;
    if (challenge == null) return;
    if (_isLast) {
      // Explicit Submit for all types — never auto-submit
      if (mounted) {
        Get.snackbar(
          'Time up',
          controller.answersCoverAllQuestions()
              ? 'Tap Submit answers to send your entry.'
              : 'Answer every question before submitting.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      return;
    }
    _goNextQuestion();
  }

  void _goNextQuestion() {
    final challenge = controller.currentChallenge.value;
    if (challenge == null || _isSubmitting) return;
    if (_isLast) {
      _submitChallenge();
      return;
    }
    _timer?.cancel();
    setState(() => currentQuestionIndex++);
    _startTimerForCurrent();
  }

  void _goBackQuestion() {
    if (currentQuestionIndex <= 0 || _isSubmitting) return;
    _timer?.cancel();
    setState(() => currentQuestionIndex--);
    _startTimerForCurrent();
  }

  Future<void> _submitChallenge() async {
    if (_isSubmitting) return;

    if (!controller.answersCoverAllQuestions()) {
      Get.snackbar(
        'Almost there',
        'Please answer all questions before submitting.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    _elapsedTimer?.cancel();
    _timer?.cancel();

    final result = await controller.submitChallenge(widget.challengeId, _elapsedSeconds);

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
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _elapsedTimer?.cancel();
    super.dispose();
  }

  Future<void> _confirmLeave() async {
    final challenge = controller.currentChallenge.value;
    final paid =
        challenge != null && challenge.billingMode == 'credits' && challenge.creditCost > 0;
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
            'Quiz Challenge',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 18.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          actions: [
            if (timeRemaining != null)
              Padding(
                padding: EdgeInsets.only(right: 16.w),
                child: Center(
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                    decoration: BoxDecoration(
                      color: (timeRemaining ?? 0) <= 10
                          ? Colors.red.withOpacity(0.1)
                          : AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      '${timeRemaining}s',
                      style: TextStyle(
                        color: (timeRemaining ?? 0) <= 10 ? Colors.red : AppColors.primary,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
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
          final progress = (currentQuestionIndex + 1) / challenge.questions.length;
          final instructions = challenge.instructions;
          final currentAnswered =
              controller.selectedAnswers.containsKey(currentQuestionIndex);
          final allAnswered = controller.answersCoverAllQuestions();
          final total = challenge.questions.length;

          return Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (instructions != null && instructions.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      instructions,
                      style: TextStyle(fontSize: 12.sp, color: colors.textPrimary),
                    ),
                  ),
                  SizedBox(height: 12.h),
                ],
                if (_isPaid)
                  Padding(
                    padding: EdgeInsets.only(bottom: 8.h),
                    child: Text(
                      'Entry: ${challenge.creditCost} credits · charged on submit',
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.orange[800],
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Text(
                      'Question ${currentQuestionIndex + 1} of $total',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Answered ${controller.selectedAnswers.length} / $total',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Text(
                      '${(_elapsedSeconds ~/ 60).toString().padLeft(2, '0')}:${(_elapsedSeconds % 60).toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: colors.textSecondary,
                        fontFamily: 'JetBrains Mono',
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: colors.border,
                  color: AppColors.primary,
                  minHeight: 4.h,
                  borderRadius: BorderRadius.circular(2.r),
                ),
                SizedBox(height: 16.h),
                Text(
                  question.text,
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
                if (currentAnswered)
                  Padding(
                    padding: EdgeInsets.only(top: 6.h),
                    child: Text(
                      'You can change your choice, then tap Next.',
                      style: TextStyle(fontSize: 11.sp, color: colors.textSecondary),
                    ),
                  ),
                SizedBox(height: 16.h),
                Expanded(
                  child: _isSubmitting
                      ? const Center(child: CircularProgressIndicator())
                      : ListView.builder(
                          itemCount: question.options.length,
                          itemBuilder: (context, index) {
                            final isSelected =
                                controller.selectedAnswers[currentQuestionIndex] == index;
                            return GestureDetector(
                              onTap: () {
                                if (_isSubmitting) return;
                                // Select only — never auto-advance (avoids accidental submit)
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
                                    fontSize: 14.sp,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                    color: isSelected ? AppColors.primary : colors.textPrimary,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    if (currentQuestionIndex > 0)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isSubmitting ? null : _goBackQuestion,
                          icon: const Icon(Icons.arrow_back, size: 16),
                          label: const Text('Previous'),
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
                        ),
                      ),
                    if (currentQuestionIndex > 0) SizedBox(width: 10.w),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _isSubmitting
                            ? null
                            : _isLast
                                ? (allAnswered ? _submitChallenge : null)
                                : _goNextQuestion,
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
                                _isLast ? 'Submit answers' : 'Next',
                                style: TextStyle(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
                if (_isLast && !allAnswered)
                  Padding(
                    padding: EdgeInsets.only(top: 8.h),
                    child: Text(
                      'Answer all $total questions to submit.',
                      style: TextStyle(fontSize: 12.sp, color: Colors.orange[800]),
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
