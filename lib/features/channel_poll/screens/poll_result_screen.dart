import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/channel_poll_controller.dart';

class PollResultScreen extends StatelessWidget {
  final String pollId;
  final String pollTitle;

  const PollResultScreen({
    super.key,
    required this.pollId,
    required this.pollTitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final controller = Get.find<ChannelPollController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchPollResults(pollId);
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
          'Results',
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

        final results = controller.pollResults;
        if (results.isEmpty) {
          return Center(
            child: Text(
              'No results available',
              style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.all(16.w),
          itemCount: results.length,
          itemBuilder: (context, catIndex) {
            final category = results[catIndex];
            return _buildCategoryResults(category, colors, controller);
          },
        );
      }),
    );
  }

  Widget _buildCategoryResults(
    dynamic category,
    AppColorScheme colors,
    ChannelPollController controller,
  ) {
    final nominees = category['nominees'] as List? ?? [];
    final totalVotes = category['totalVotes'] ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category header
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Row(
            children: [
              Text(
                category['name'] ?? '',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.bold,
                  color: colors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '$totalVotes votes',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),

        // Nominees with progress bars (WhatsApp style)
        ...nominees.map((nominee) {
          final voteCount = nominee['voteCount'] ?? 0;
          final percentage = nominee['percentage'] ?? 0.0;
          final photo = nominee['photo'];
          final name = nominee['name'] ?? '';

          return Container(
            margin: EdgeInsets.only(bottom: 10.h),
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Photo
                    Container(
                      width: 36.w,
                      height: 36.w,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6.r),
                        color: colors.border,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: photo != null && photo.toString().isNotEmpty
                          ? Image.network(
                              ApiEndpoints.minioImageUrl(photo.toString()),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.person,
                                color: colors.textSecondary,
                                size: 18.sp,
                              ),
                            )
                          : Icon(
                              Icons.person,
                              color: colors.textSecondary,
                              size: 18.sp,
                            ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        name,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w500,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '$voteCount',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      '${percentage.round()}%',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                // Progress bar (WhatsApp style)
                ClipRRect(
                  borderRadius: BorderRadius.circular(4.r),
                  child: LinearProgressIndicator(
                    value: totalVotes > 0 ? voteCount / totalVotes : 0,
                    backgroundColor: colors.border,
                    color: AppColors.primary,
                    minHeight: 6.h,
                  ),
                ),
              ],
            ),
          );
        }),

        SizedBox(height: 20.h),
      ],
    );
  }
}
