import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import '../controllers/challenge_controller.dart';
import 'quiz_challenge_screen.dart';
import 'fastest_answer_screen.dart';
import 'question_of_day_screen.dart';

class ChallengeResultScreen extends StatefulWidget {
  final String challengeId;

  const ChallengeResultScreen({super.key, required this.challengeId});

  @override
  State<ChallengeResultScreen> createState() => _ChallengeResultScreenState();
}

class _ChallengeResultScreenState extends State<ChallengeResultScreen> {
  final controller = Get.isRegistered<ChallengeController>()
      ? Get.find<ChallengeController>()
      : Get.put(ChallengeController());
  Map<String, dynamic>? _resultData;
  bool _isLoading = true;
  String? _error;
  int _userRank = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadResult();
    });
  }

  Future<void> _loadResult() async {
    try {
      final data = await controller.fetchChallengeResult(widget.challengeId);
      if (mounted) {
        setState(() {
          _resultData = data;
          _isLoading = false;
        });
        _calculateUserRank();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Could not load results';
          _isLoading = false;
        });
      }
    }
  }

  void _calculateUserRank() {
    if (_resultData == null) return;
    final apiRank = _resultData!['rank'];
    if (apiRank is int && apiRank > 0) {
      _userRank = apiRank;
      return;
    }
    final participation = _resultData!['participation'];
    final leaderboard = _resultData!['leaderboard'] as List? ?? [];
    if (participation == null || leaderboard.isEmpty) return;

    final userData = SharedPrefs.getUserData();
    final currentUserId =
        userData?['_id']?.toString() ?? userData?['id']?.toString();
    if (currentUserId == null || currentUserId.isEmpty) return;

    for (int i = 0; i < leaderboard.length; i++) {
      final entry = leaderboard[i];
      final entryUser = entry['user'];
      final entryUserId =
          entryUser?['_id']?.toString() ?? entryUser?['id']?.toString();
      if (entryUserId != null && entryUserId == currentUserId) {
        _userRank = i + 1;
        break;
      }
    }
  }

  bool get _isWinner => _resultData?['isWinner'] == true;
  int get _numberOfWinners =>
      (_resultData?['challenge']?['numberOfWinners'] as num?)?.toInt() ?? 1;

  /// Challenge completed, user played, no gold yet — winners may still be processing.
  bool get _isFinalizing {
    final data = _resultData;
    if (data == null) return false;
    final status = (data['challenge']?['status'] ?? '').toString();
    if (status != 'completed' || _isWinner) return false;
    if (data['participation'] == null) return false;
    return data['resultsFinalized'] != true;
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
          'Results',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline,
                          size: 48.sp, color: colors.textSecondary),
                      SizedBox(height: 12.h),
                      Text(_error!,
                          style: TextStyle(
                              color: colors.textSecondary, fontSize: 14.sp)),
                      SizedBox(height: 16.h),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _isLoading = true;
                            _error = null;
                          });
                          _loadResult();
                        },
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary),
                        child: const Text('Retry',
                            style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                )
              : _buildContent(colors),
    );
  }

  Widget _buildContent(AppColorScheme colors) {
    if (_resultData == null) {
      return Center(
        child: Text('No results available',
            style: TextStyle(color: colors.textSecondary, fontSize: 14.sp)),
      );
    }
    final data = _resultData!;
    final challenge = data['challenge'] ?? {};
    final participation = data['participation'];
    final leaderboard = data['leaderboard'] as List? ?? [];
    final challengeStatus = (challenge['status'] ?? '').toString();
    final instructions = (challenge['instructions'] ?? '').toString();
    final disbursementStatus =
        (data['disbursementStatus'] ?? '').toString();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        setState(() {
          _isLoading = true;
          _error = null;
        });
        await _loadResult();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // WIN banner
          if (_isWinner)
            Container(
              width: double.infinity,
              margin: EdgeInsets.only(bottom: 16.h),
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFD4AF37), Color(0xFFF5D060)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Row(
                children: [
                  Icon(Icons.emoji_events, color: Colors.white, size: 36.sp),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'You won!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          _prizeLine(challenge, data),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.95),
                            fontSize: 12.sp,
                          ),
                        ),
                        if (disbursementStatus.isNotEmpty)
                          Padding(
                            padding: EdgeInsets.only(top: 4.h),
                            child: Text(
                              'Prize status: ${disbursementStatus.toUpperCase()}',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Title
          Text(
            (challenge['title'] ?? '').toString(),
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            'Winners: $_numberOfWinners · Rank: ${_userRank > 0 ? '#$_userRank' : participation != null ? 'outside top list' : '—'}',
            style: TextStyle(fontSize: 12.sp, color: colors.textSecondary),
          ),
          SizedBox(height: 16.h),

          // Payout still processing — do not imply "you lost"
          if (_isFinalizing) ...[
            Container(
              width: double.infinity,
              margin: EdgeInsets.only(bottom: 16.h),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: AppColors.primary.withOpacity(0.35)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 16.w,
                    height: 16.w,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: AppColorScheme.of(context).accentText,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      'Results are being finalized. Winners will appear here in a moment — pull to refresh.',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColorScheme.of(context).accentText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Score Card
          if (participation != null) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary,
                    AppColors.primary.withOpacity(0.8)
                  ],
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
                  Text('Your Score',
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 14.sp)),
                  SizedBox(height: 8.h),
                  Builder(
                    builder: (context) {
                      final maxScore = (challenge['maxScore'] as num?)?.toInt() ??
                          (challenge['questionCount'] as num?)?.toInt() ??
                          0;
                      final scoreLabel = maxScore > 0
                          ? '${participation['score']} / $maxScore'
                          : '${participation['score']}';
                      return Text(
                        '$scoreLabel correct answers',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.8), fontSize: 12.sp),
                      );
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
          ] else if (challengeStatus == 'active') ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: AppColors.primary.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This challenge is live',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _openPlay(challenge),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Play now'),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
          ],

          // Instructions
          if (instructions.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Instructions',
                      style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary)),
                  SizedBox(height: 6.h),
                  Text(instructions,
                      style: TextStyle(
                          fontSize: 12.sp, color: colors.textSecondary)),
                ],
              ),
            ),
            SizedBox(height: 16.h),
          ],

          // Reward
          if ((challenge['rewardText'] ?? '').toString().isNotEmpty) ...[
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
                      challenge['rewardText'].toString(),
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
                child: Text('No participants yet',
                    style:
                        TextStyle(color: colors.textSecondary, fontSize: 13.sp)),
              ),
            )
          else
            ...leaderboard.asMap().entries.map((entry) {
              final idx = entry.key;
              final entry_ = entry.value;
              final user = entry_['user'];
              final isCurrentUser = _userRank == (idx + 1);
              final isTop3 = idx < 3;

              return Container(
                margin: EdgeInsets.only(bottom: 8.h),
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: isCurrentUser
                      ? (_isWinner
                          ? Color(0xFFD4AF37).withOpacity(0.15)
                          : AppColors.primary.withOpacity(0.15))
                      : isTop3
                          ? AppColors.primary.withOpacity(0.05)
                          : colors.surface,
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: isCurrentUser
                        ? (_isWinner ? Color(0xFFD4AF37) : AppColors.primary)
                        : isTop3
                            ? AppColors.primary.withOpacity(0.2)
                            : colors.border,
                    width: isCurrentUser ? 2 : 1,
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
                          fontWeight:
                              isCurrentUser ? FontWeight.w700 : FontWeight.w500,
                          color: isCurrentUser
                              ? (_isWinner
                                  ? Color(0xFFB8860B)
                                  : AppColors.primary)
                              : colors.textPrimary,
                        ),
                      ),
                    ),
                    if (isCurrentUser && _isWinner)
                      Padding(
                        padding: EdgeInsets.only(right: 8.w),
                        child: Icon(Icons.emoji_events,
                            size: 16.sp, color: Color(0xFFD4AF37)),
                      ),
                    Text(
                      '${entry_['score'] ?? 0} pts',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: isCurrentUser
                            ? (_isWinner
                                ? Color(0xFFB8860B)
                                : AppColors.primary)
                            : colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }),
          SizedBox(height: 24.h),
        ],
      ),
      ),
    );
  }

  String _prizeLine(Map challenge, Map data) {
    final label = (data['challenge']?['prizeLabel'] ??
            challenge['prizeLabel'] ??
            '')
        .toString();
    final value =
        (data['challenge']?['prizeValue'] ?? challenge['prizeValue'] ?? '')
            .toString();
    final currency =
        (data['challenge']?['currency'] ?? challenge['currency'] ?? '')
            .toString();
    if (label.isNotEmpty && value.isNotEmpty) {
      return currency.isNotEmpty ? '$label · $currency $value' : '$label · $value';
    }
    if (label.isNotEmpty) return label;
    final reward = (challenge['rewardText'] ?? '').toString();
    return reward.isNotEmpty ? reward : 'Congratulations!';
  }

  void _openPlay(Map challenge) {
    final type = (challenge['type'] ?? '').toString();
    final id = widget.challengeId;
    switch (type) {
      case 'fastest_answer':
        Get.to(() => FastestAnswerScreen(challengeId: id));
        break;
      case 'question_of_day':
        Get.to(() => QuestionOfDayScreen(challengeId: id));
        break;
      default:
        Get.to(() => QuizChallengeScreen(challengeId: id));
    }
  }
}
