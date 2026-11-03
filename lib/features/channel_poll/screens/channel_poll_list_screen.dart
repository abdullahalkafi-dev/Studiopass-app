import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/channel_poll/controllers/channel_poll_controller.dart';
import 'package:studiopass/features/channel_poll/models/channel_poll_model.dart';
import 'package:studiopass/features/channel_poll/screens/category_detail_screen.dart';
import 'package:studiopass/features/channel_poll/screens/poll_result_screen.dart';
import 'package:studiopass/core/widgets/app_states.dart';

class ChannelPollListScreen extends StatelessWidget {
  final String stationId;
  final String stationName;

  const ChannelPollListScreen({
    super.key,
    required this.stationId,
    required this.stationName,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final pollController = Get.isRegistered<ChannelPollController>()
        ? Get.find<ChannelPollController>()
        : Get.put(ChannelPollController());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      pollController.fetchPolls(stationId);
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
          stationName.isNotEmpty ? '$stationName Polls' : 'Channel Polls',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Obx(() {
        if (pollController.isLoading.value) {
          return AppSkeletons.cards();
        }

        final polls = pollController.polls;

        if (polls.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.how_to_vote_outlined, size: 48.sp, color: colors.textSecondary),
                SizedBox(height: 12.h),
                Text(
                  'No polls found for this channel',
                  style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.all(16.w),
          itemCount: polls.length,
          itemBuilder: (context, index) {
            final poll = polls[index];
            final isActive = poll.isActive;
            return GestureDetector(
              onTap: () {
                if (poll.status == 'completed') {
                  Get.to(() => PollResultScreen(pollId: poll.id, pollTitle: poll.title));
                } else {
                  Get.to(() => CategoryDetailScreen(pollId: poll.id, pollTitle: poll.title));
                }
              },
              child: Container(
                margin: EdgeInsets.only(bottom: 12.h),
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: isActive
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
                            color: isActive
                                ? Colors.green.withOpacity(0.1)
                                : (poll.status == 'scheduled'
                                    ? Colors.amber.withOpacity(0.15)
                                    : Colors.grey.withOpacity(0.1)),
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: Text(
                            poll.status.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w700,
                              color: isActive
                                  ? Colors.green[700]
                                  : (poll.status == 'scheduled'
                                      ? Colors.amber[800]
                                      : Colors.grey[600]),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: Text(
                            poll.billingMode.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          poll.status == 'scheduled'
                              ? 'Starts ${_formatDate(poll.startDate)}'
                              : (isActive
                                  ? 'Closes ${_formatDate(poll.endDate)}'
                                  : 'Ended ${_formatDate(poll.endDate)}'),
                          style: TextStyle(fontSize: 10.sp, color: colors.textSecondary),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      poll.title,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    if (poll.description != null && poll.description!.isNotEmpty) ...[
                      SizedBox(height: 4.h),
                      Text(
                        poll.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.sp, color: colors.textSecondary),
                      ),
                    ],
                    SizedBox(height: 10.h),
                    Row(
                      children: [
                        Icon(Icons.category_outlined, size: 14.sp, color: colors.textSecondary),
                        SizedBox(width: 4.w),
                        Text(
                          '${poll.categories.length} categories',
                          style: TextStyle(fontSize: 11.sp, color: colors.textSecondary),
                        ),
                        SizedBox(width: 12.w),
                        Icon(Icons.how_to_vote_outlined, size: 14.sp, color: colors.textSecondary),
                        SizedBox(width: 4.w),
                        Text(
                          '${poll.totalVotes} votes',
                          style: TextStyle(fontSize: 11.sp, color: colors.textSecondary),
                        ),
                        const Spacer(),
                          Text(
                            poll.status == 'completed'
                                ? 'View Results'
                                : (poll.status == 'scheduled' ? 'Upcoming' : 'Vote Now'),
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: poll.status == 'scheduled' ? Colors.amber[800] : AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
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
