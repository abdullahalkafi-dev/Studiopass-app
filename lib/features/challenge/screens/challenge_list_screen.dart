import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/challenge_controller.dart';
import '../models/challenge_model.dart';
import 'quiz_challenge_screen.dart';
import 'fastest_answer_screen.dart';
import 'question_of_day_screen.dart';
import 'challenge_result_screen.dart';
import 'package:studiopass/core/widgets/app_states.dart';

class ChallengeListScreen extends StatefulWidget {
  final String stationId;
  final String stationName;

  const ChallengeListScreen({
    super.key,
    required this.stationId,
    required this.stationName,
  });

  @override
  State<ChallengeListScreen> createState() => _ChallengeListScreenState();
}

class _ChallengeListScreenState extends State<ChallengeListScreen> {
  final controller = Get.put(ChallengeController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Always open on a clean view — previous session may have left Past/Upcoming selected
      controller.setListFilter(ChallengeListFilter.all);
      controller.fetchChallenges(widget.stationId);
    });
  }

  void _openChallenge(ChallengeModel challenge) {
    if (challenge.status == 'active' && !challenge.hasParticipated) {
      if (challenge.billingMode == 'credits' && challenge.creditCost > 0) {
        _showPaidConfirmModal(challenge);
        return;
      }
      _goToPlay(challenge);
      return;
    }
    // Completed, cancelled, scheduled, or already played → results / detail
    Get.to(() => ChallengeResultScreen(challengeId: challenge.id))?.then((_) {
      if (!mounted) return;
      controller.fetchChallenges(widget.stationId);
    });
  }

  void _goToPlay(ChallengeModel challenge) {
    Future<void>? nav;
    switch (challenge.type) {
      case 'quiz':
        nav = Get.to(() => QuizChallengeScreen(challengeId: challenge.id));
        break;
      case 'fastest_answer':
        nav = Get.to(() => FastestAnswerScreen(challengeId: challenge.id));
        break;
      case 'question_of_day':
        nav = Get.to(() => QuestionOfDayScreen(challengeId: challenge.id));
        break;
      default:
        nav = Get.to(() => QuizChallengeScreen(challengeId: challenge.id));
    }
    nav?.then((_) {
      if (!mounted) return;
      // Sync PLAYED badge / tap targets with server after play/result
      controller.fetchChallenges(widget.stationId);
    });
  }

  Future<void> _showPaidConfirmModal(ChallengeModel challenge) async {
    int? balance;
    bool loadingBalance = true;
    bool balanceFailed = false;

    Future<int?> loadBalance() async {
      loadingBalance = true;
      balanceFailed = false;
      final result = await controller.fetchCreditBalance();
      if (!mounted) return result;
      setState(() {
        loadingBalance = false;
        balance = result;
        balanceFailed = result == null;
      });
      return result;
    }

    await loadBalance();
    if (!mounted) return;

    final cost = challenge.creditCost;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final colors = AppColorScheme.of(ctx);
            final canAfford = balance != null && balance! >= cost;
            final after = balance != null ? balance! - cost : null;
            final showPlayAnyway = balanceFailed;

            return AlertDialog(
              backgroundColor: colors.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
              title: Text(
                'Join paid challenge?',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge.title,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    _modalRow('Entry cost', '$cost Studio Credit${cost > 1 ? 's' : ''}', colors),
                    if (loadingBalance)
                      _modalRow('Your balance', 'Loading…', colors)
                    else
                      _modalRow(
                        'Your balance',
                        balance != null ? '$balance Studio Credits' : 'Could not load',
                        colors,
                      ),
                    if (after != null)
                      _modalRow('After you submit', '$after Studio Credits', colors),
                    SizedBox(height: 8.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(10.w),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(color: Colors.amber.withOpacity(0.3)),
                      ),
                      child: Text(
                        'Prize: ${challenge.prizeDisplay}',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber[900],
                        ),
                      ),
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      'Studio Credits are taken when you submit, not when you open the challenge.',
                      style: TextStyle(fontSize: 11.sp, color: colors.textSecondary),
                    ),
                    if (balanceFailed) ...[
                      SizedBox(height: 8.h),
                      Text(
                        'Balance could not load. You can retry, or play anyway — Studio Credits are still charged on submit if you have enough.',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w500,
                          color: Colors.orange[900],
                        ),
                      ),
                    ],
                    if (!loadingBalance && balance != null && !canAfford) ...[
                      SizedBox(height: 8.h),
                      Text(
                        'Not enough Studio Credits to join this challenge.',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.red[700],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                if (balanceFailed)
                  TextButton(
                    onPressed: loadingBalance
                        ? null
                        : () async {
                            setDialogState(() => loadingBalance = true);
                            final result = await controller.fetchCreditBalance();
                            if (!ctx.mounted) return;
                            setDialogState(() {
                              loadingBalance = false;
                              balance = result;
                              balanceFailed = result == null;
                            });
                          },
                    child: Text(
                      loadingBalance ? 'Retrying…' : 'Retry',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text('Cancel', style: TextStyle(color: colors.textSecondary)),
                ),
                if (showPlayAnyway && !loadingBalance)
                  TextButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _goToPlay(challenge);
                    },
                    style: TextButton.styleFrom(foregroundColor: Colors.orange[800]),
                    child: Text(
                      'Play anyway',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  )
                else
                  TextButton(
                    onPressed: (!loadingBalance && canAfford)
                        ? () {
                            Navigator.of(ctx).pop();
                            _goToPlay(challenge);
                          }
                        : null,
                    style: TextButton.styleFrom(
                      foregroundColor: canAfford ? AppColors.primary : colors.textSecondary,
                    ),
                    child: Text(
                      loadingBalance
                          ? 'Please wait…'
                          : canAfford
                              ? 'Confirm & play'
                              : balanceFailed
                                  ? 'Confirm & play'
                                  : 'Not enough Studio Credits',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _modalRow(String label, String value, AppColorScheme colors) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 12.sp, color: colors.textSecondary),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
        ],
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

  String _statusLabel(String status) {
    switch (status) {
      case 'active':
        return 'ACTIVE';
      case 'scheduled':
        return 'UPCOMING';
      case 'completed':
        return 'COMPLETED';
      case 'cancelled':
        return 'CANCELLED';
      default:
        return status.toUpperCase();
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
          widget.stationName.isNotEmpty ? widget.stationName : 'Challenges',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildFilterChips(colors),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.challenges.isEmpty) {
                return AppSkeletons.cards();
              }

              // Swipeable filter pages — same pattern as Calls (All / Missed)
              return PageView(
                controller: controller.listPageController,
                onPageChanged: controller.onListPageChanged,
                children: [
                  for (final filter in ChallengeController.filterTabs)
                    _buildFilterPage(filter, colors),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPage(ChallengeListFilter filter, AppColorScheme colors) {
    final items = controller.challengesForFilter(filter);
    final emptyCopy = switch (filter) {
      ChallengeListFilter.active => 'No active challenges right now',
      ChallengeListFilter.upcoming => 'No upcoming challenges',
      ChallengeListFilter.past => 'No past challenges',
      ChallengeListFilter.all => 'No challenges yet',
    };

    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => controller.fetchChallenges(widget.stationId),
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
                    emptyCopy,
                    style: TextStyle(
                        color: colors.textSecondary, fontSize: 14.sp),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => controller.fetchChallenges(widget.stationId),
      color: AppColors.primary,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(16.w),
        itemCount: items.length,
        itemBuilder: (context, index) {
          return _buildChallengeCard(items[index], colors);
        },
      ),
    );
  }

  Widget _buildFilterChips(AppColorScheme colors) {
    return Obx(() {
      final selected = controller.listFilter.value;
      Widget chip(ChallengeListFilter f, String label) {
        final isOn = selected == f;
        return Padding(
          padding: EdgeInsets.only(right: 8.w),
          child: ChoiceChip(
            label: Text(label),
            selected: isOn,
            onSelected: (_) => controller.setListFilter(f),
            selectedColor: AppColors.primary.withOpacity(0.15),
            labelStyle: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: isOn ? AppColors.primary : colors.textSecondary,
            ),
          ),
        );
      }

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        child: Row(
          children: [
            chip(ChallengeListFilter.all, 'All'),
            chip(ChallengeListFilter.active, 'Active'),
            chip(ChallengeListFilter.upcoming, 'Upcoming'),
            chip(ChallengeListFilter.past, 'Past'),
          ],
        ),
      );
    });
  }

  Widget _buildChallengeCard(ChallengeModel challenge, AppColorScheme colors) {
    final statusColor = _statusColor(challenge.status);
    final canPlay =
        challenge.status == 'active' && !challenge.hasParticipated;

    return GestureDetector(
      onTap: () => _openChallenge(challenge),
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: challenge.status == 'active'
                ? AppColors.primary.withOpacity(0.3)
                : colors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    _statusLabel(challenge.status),
                    style: TextStyle(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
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
                if (challenge.hasParticipated) ...[
                  SizedBox(width: 6.w),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                    decoration: BoxDecoration(
                      color: Colors.teal.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                    child: Text(
                      'PLAYED',
                      style: TextStyle(
                        fontSize: 9.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.teal[700],
                      ),
                    ),
                  ),
                ],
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
              style: TextStyle(fontSize: 12.sp, color: colors.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 6.h),
            Text(
              _scheduleLabel(challenge),
              style: TextStyle(fontSize: 11.sp, color: colors.textSecondary),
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
                  Icon(Icons.emoji_events_outlined,
                      size: 13.sp, color: Colors.amber[800]),
                  SizedBox(width: 4.w),
                  Flexible(
                    child: Text(
                      'Prize: ${challenge.prizeDisplay}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber[900],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (challenge.billingMode == 'credits' && challenge.creditCost > 0)
              Padding(
                padding: EdgeInsets.only(top: 6.h),
                child: Text(
                  'Entry: ${challenge.creditCost} credit${challenge.creditCost > 1 ? 's' : ''}',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.orange[800],
                  ),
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
                Text(
                  canPlay
                      ? 'Tap to play'
                      : challenge.hasParticipated
                          ? 'View results'
                          : challenge.status == 'scheduled'
                              ? 'Starts soon'
                              : 'View results',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: canPlay ? AppColors.primary : colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _scheduleLabel(ChallengeModel c) {
    DateTime? start = c.startsAt ?? c.startDate;
    DateTime? end = c.endsAt ?? c.endDate;
    String fmt(DateTime? d) {
      if (d == null) return '—';
      final t = d.toLocal();
      final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
      final m = t.minute.toString().padLeft(2, '0');
      final period = t.hour >= 12 ? 'PM' : 'AM';
      return '${t.day}/${t.month} $h:$m $period';
    }

    return '${fmt(start)} → ${fmt(end)}';
  }
}
