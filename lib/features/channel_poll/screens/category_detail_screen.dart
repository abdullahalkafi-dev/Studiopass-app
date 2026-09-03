import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/channel_poll_controller.dart';
import '../models/channel_poll_model.dart';

class CategoryDetailScreen extends StatelessWidget {
  final String pollId;
  final String pollTitle;

  const CategoryDetailScreen({
    super.key,
    required this.pollId,
    required this.pollTitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final controller = Get.find<ChannelPollController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchPollById(pollId);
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
          pollTitle,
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

        final poll = controller.currentPoll.value;
        if (poll == null) {
          return const Center(child: Text('Poll not found'));
        }

        final isScheduled = poll.status == 'scheduled';
        return Column(
          children: [
            if (isScheduled)
              Container(
                width: double.infinity,
                margin: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(color: Colors.amber.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule, color: Colors.amber[800], size: 18.sp),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        'Voting opens on ${_formatDate(poll.startDate)}. Stay tuned for the broadcast!',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber[900],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.all(16.w),
                itemCount: poll.categories.length,
                itemBuilder: (context, catIndex) {
                  final category = poll.categories[catIndex];
                  return _buildCategorySection(category, catIndex, poll, colors, controller);
                },
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildCategorySection(
    PollCategory category,
    int catIndex,
    ChannelPollModel poll,
    AppColorScheme colors,
    ChannelPollController controller,
  ) {
    final categoryHasVoted = category.nominees.any((n) => n.isVotedByMe);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category Header
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: categoryHasVoted
                ? Colors.green.withOpacity(0.08)
                : AppColors.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: categoryHasVoted ? Colors.green.withOpacity(0.2) : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                category.name,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              if (categoryHasVoted)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check, color: Colors.white, size: 12.sp),
                      SizedBox(width: 4.w),
                      Text(
                        'VOTED',
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 12.h),

        // Nominees
        ...category.nominees.asMap().entries.map((entry) {
          final nomIndex = entry.key;
          final nominee = entry.value;
          return _buildNomineeCard(
            nominee,
            catIndex,
            nomIndex,
            poll.isActive,
            categoryHasVoted,
            colors,
            controller,
          );
        }),

        SizedBox(height: 24.h),
      ],
    );
  }

  Widget _buildNomineeCard(
    PollNominee nominee,
    int catIndex,
    int nomIndex,
    bool isActive,
    bool categoryHasVoted,
    AppColorScheme colors,
    ChannelPollController controller,
  ) {
    return GestureDetector(
      onTap: () async {
        final poll = controller.currentPoll.value;
        if (!isActive) {
          if (poll != null && poll.status == 'scheduled') {
            Get.snackbar(
              'Poll Upcoming',
              'Voting will open when the broadcast begins at ${_formatDate(poll.startDate)}.',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.amber[800],
              colorText: Colors.white,
            );
          }
          return;
        }

        if (categoryHasVoted) {
          Get.snackbar(
            'Already Voted',
            'You have already submitted a vote for this category.',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.amber[800],
            colorText: Colors.white,
          );
          return;
        }

        if (poll == null) return;

        if (poll.billingMode == 'credits') {
          final confirm = await Get.dialog<bool>(
            AlertDialog(
              title: const Text('Confirm Paid Vote'),
              content: Text('Voting in this poll requires ${poll.creditCost} credits. Would you like to proceed?'),
              actions: [
                TextButton(
                  onPressed: () => Get.back(result: false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Get.back(result: true),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  child: const Text('Confirm Vote', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
          if (confirm != true) return;
        }

        final success = await controller.votePoll(
          poll.id,
          catIndex,
          nomIndex,
        );
        if (success) {
          // Refresh poll data
          controller.fetchPollById(poll.id);
          Get.snackbar(
            'Vote Recorded',
            'Your vote has been submitted!',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        }
      } : null,
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: nominee.isVotedByMe
                ? AppColors.primary
                : (categoryHasVoted ? colors.border : colors.border),
            width: nominee.isVotedByMe ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Photo
                Container(
                  width: 48.w,
                  height: 48.w,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8.r),
                    color: colors.border,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: nominee.photo != null && nominee.photo!.isNotEmpty
                      ? Image.network(
                          ApiEndpoints.minioImageUrl(nominee.photo!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.person,
                            color: colors.textSecondary,
                            size: 24.sp,
                          ),
                        )
                      : Icon(
                          Icons.person,
                          color: colors.textSecondary,
                          size: 24.sp,
                        ),
                ),
                SizedBox(width: 12.w),

                // Name + Description
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              nominee.name,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          if (nominee.isVotedByMe)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                              child: Text(
                                'YOUR VOTE',
                                style: TextStyle(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (nominee.description != null && nominee.description!.isNotEmpty) ...[
                        SizedBox(height: 2.h),
                        Text(
                          nominee.description!,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: colors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: 8.w),

                // Vote indicator icon
                if (nominee.isVotedByMe)
                  Icon(Icons.check_circle, color: AppColors.primary, size: 22.sp)
                else if (categoryHasVoted)
                  Icon(Icons.radio_button_unchecked, color: colors.textSecondary.withOpacity(0.4), size: 20.sp)
                else if (isActive)
                  Icon(Icons.radio_button_unchecked, color: colors.textSecondary, size: 20.sp),
              ],
            ),

            // Vote statistics progress bar (visible after voting)
            if (categoryHasVoted) ...[
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4.r),
                      child: LinearProgressIndicator(
                        value: nominee.percentage / 100,
                        minHeight: 6.h,
                        backgroundColor: colors.border,
                        color: nominee.isVotedByMe ? AppColors.primary : colors.textSecondary.withOpacity(0.5),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Text(
                    '${nominee.percentage.toInt()}% (${nominee.voteCount})',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: nominee.isVotedByMe ? FontWeight.bold : FontWeight.normal,
                      color: nominee.isVotedByMe ? AppColors.primary : colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final h = local.hour > 12 ? local.hour - 12 : (local.hour == 0 ? 12 : local.hour);
    final m = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '${local.day}/${local.month}/${local.year} $h:$m $period';
  }
}
