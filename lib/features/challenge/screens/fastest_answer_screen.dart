import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/challenge_controller.dart';
import 'challenge_result_screen.dart';

class FastestAnswerScreen extends StatefulWidget {
  final String challengeId;

  const FastestAnswerScreen({super.key, required this.challengeId});

  @override
  State<FastestAnswerScreen> createState() => _FastestAnswerScreenState();
}

class _FastestAnswerScreenState extends State<FastestAnswerScreen> {
  final controller = Get.put(ChallengeController());
  int? timeRemaining;
  Timer? _timer;
  int _elapsedSeconds = 0;
  Timer? _elapsedTimer;
  bool _hasSubmitted = false;

  @override
  void initState() {
    super.initState();
    _loadChallenge();
  }

  Future<void> _loadChallenge() async {
    await controller.fetchChallengeById(widget.challengeId);
    final challenge = controller.currentChallenge.value;
    if (challenge != null && challenge.questions.isNotEmpty) {
      final q = challenge.questions.first;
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
        if (!_hasSubmitted) _submitChallenge();
      }
    });
  }

  void _startElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _elapsedSeconds++;
    });
  }

  Future<void> _submitChallenge() async {
    if (_hasSubmitted) return;
    _hasSubmitted = true;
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
          'Fastest Answer',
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
                    color: (timeRemaining ?? 0) <= 5
                        ? Colors.red.withOpacity(0.1)
                        : AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    '${timeRemaining}s',
                    style: TextStyle(
                      color: (timeRemaining ?? 0) <= 5 ? Colors.red : AppColors.primary,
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

        final question = challenge.questions.first;

        return Padding(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timer warning
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Row(
                  children: [
                    Icon(Icons.speed, color: Colors.orange, size: 20.sp),
                    SizedBox(width: 8.w),
                    Text(
                      'Be the fastest to answer correctly!',
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: Colors.orange[800],
                        fontWeight: FontWeight.w500,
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
                        Future.delayed(const Duration(milliseconds: 300), () {
                          _submitChallenge();
                        });
                      },
                      child: Container(
                        margin: EdgeInsets.only(bottom: 12.h),
                        padding: EdgeInsets.all(16.w),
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
                            fontSize: 16.sp,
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
