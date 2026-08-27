import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/challenge_controller.dart';
import 'challenge_result_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _loadChallenge();
  }

  Future<void> _loadChallenge() async {
    await controller.fetchChallengeById(widget.challengeId);
    final challenge = controller.currentChallenge.value;
    if (challenge != null && challenge.questions.isNotEmpty) {
      final q = challenge.questions[currentQuestionIndex];
      if (q.timeLimit != null) {
        _startTimer(q.timeLimit!);
      }
      _startElapsedTimer();
    }
  }

  void _startTimer(int seconds) {
    setState(() => timeRemaining = seconds);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (timeRemaining != null && timeRemaining! > 0) {
        setState(() => timeRemaining = timeRemaining! - 1);
      } else {
        timer.cancel();
        _nextQuestion();
      }
    });
  }

  void _startElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _elapsedSeconds++;
    });
  }

  void _nextQuestion() {
    _timer?.cancel();
    final challenge = controller.currentChallenge.value;
    if (challenge == null) return;

    if (currentQuestionIndex < challenge.questions.length - 1) {
      setState(() => currentQuestionIndex++);
      final q = challenge.questions[currentQuestionIndex];
      if (q.timeLimit != null) {
        _startTimer(q.timeLimit!);
      }
    } else {
      _submitChallenge();
    }
  }

  Future<void> _submitChallenge() async {
    _elapsedTimer?.cancel();
    _timer?.cancel();
    final result = await controller.submitChallenge(widget.challengeId, _elapsedSeconds);
    if (result != null && mounted) {
      Get.off(() => ChallengeResultScreen(challengeId: widget.challengeId));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _elapsedTimer?.cancel();
    super.dispose();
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

        return Padding(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Progress
              Row(
                children: [
                  Text(
                    'Question ${currentQuestionIndex + 1} of ${challenge.questions.length}',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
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
              SizedBox(height: 24.h),

              // Question
              Text(
                question.text,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              SizedBox(height: 24.h),

              // Options
              Expanded(
                child: ListView.builder(
                  itemCount: question.options.length,
                  itemBuilder: (context, index) {
                    final isSelected = controller.selectedAnswers[currentQuestionIndex] == index;
                    return GestureDetector(
                      onTap: () {
                        controller.selectAnswer(currentQuestionIndex, index);
                        // Auto-advance after selection
                        Future.delayed(const Duration(milliseconds: 300), () {
                          _nextQuestion();
                        });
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
                            color: isSelected
                                ? AppColors.primary
                                : colors.border,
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
            ],
          ),
        );
      }),
    );
  }
}
