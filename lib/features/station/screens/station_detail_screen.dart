import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/core/models/poll_model.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/features/poll/controllers/poll_controller.dart';
import 'package:studiopass/features/poll/screens/poll_detail_screen.dart';
import 'package:studiopass/features/challenge/screens/challenge_list_screen.dart';
import 'package:studiopass/features/channel_poll/controllers/channel_poll_controller.dart';
import 'package:studiopass/features/channel_poll/screens/channel_poll_list_screen.dart';
import 'package:studiopass/features/channel_poll/screens/category_detail_screen.dart';
import 'package:studiopass/features/channel_poll/screens/poll_result_screen.dart';

class StationDetailScreen extends StatelessWidget {
  const StationDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final initialStation = Get.arguments as StationModel?;
    if (initialStation == null) {
      return const Scaffold(body: Center(child: Text('Station not found')));
    }
    final colors = AppColorScheme.of(context);
    final homeController = Get.find<HomeController>();

    // Initialize poll controller and fetch active polls for this station
    final pollController = Get.isRegistered<PollController>(tag: 'station_polls')
        ? Get.find<PollController>(tag: 'station_polls')
        : Get.put(PollController(), tag: 'station_polls');
    // Initialize channel poll controller for channel polls
    final channelPollController = Get.isRegistered<ChannelPollController>(tag: 'station_channel_polls')
        ? Get.find<ChannelPollController>(tag: 'station_channel_polls')
        : Get.put(ChannelPollController(), tag: 'station_channel_polls');

    // Always re-fetch active polls for the current station
    WidgetsBinding.instance.addPostFrameCallback((_) {
      pollController.refreshPolls(stationId: initialStation.id, status: 'active');
      if (initialStation.category.toLowerCase() == 'channel') {
        channelPollController.fetchPolls(initialStation.id);
      }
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
          'Station Profile',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Obx(() {
        // Find live version from controller lists
        StationModel station = initialStation;
        for (final list in [
          homeController.radioList,
          homeController.tvList,
          homeController.channelsList,
        ]) {
          final idx = list.indexWhere((s) => s.id == initialStation.id);
          if (idx != -1) {
            station = list[idx];
            break;
          }
        }

        final logoUrl = ProfileController.resolveAvatarUrl(station.logo);
        final coverUrl = ProfileController.resolveAvatarUrl(station.coverImage);
        final categoryLabel =
            station.category[0].toUpperCase() +
            station.category.substring(1);

        return RefreshIndicator(
          onRefresh: () async {
            // Parallel — was 3 sequential awaits (3× RTT)
            await Future.wait([
              homeController.fetchRadios(),
              homeController.fetchTVs(),
              homeController.fetchChannels(),
            ]);
          },
          color: AppColors.primary,
          backgroundColor: colors.surface,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Cover Image ───
                GestureDetector(
                  onTap: coverUrl.isNotEmpty
                      ? () => _showFullscreenImage(context, coverUrl)
                      : null,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12.r),
                          color: colors.surface,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: coverUrl.isNotEmpty
                            ? Image.network(
                                coverUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    _buildCoverPlaceholder(colors),
                              )
                            : _buildCoverPlaceholder(colors),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 12.h),

                // ─── Logo + Name + Description ───
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Logo (overlapping cover bottom)
                      Transform.translate(
                        offset: Offset(0, -30.w),
                        child: GestureDetector(
                          onTap: logoUrl.isNotEmpty
                              ? () => _showFullscreenImage(context, logoUrl)
                              : null,
                          child: Container(
                            width: 80.w,
                            height: 80.w,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12.r),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: logoUrl.isNotEmpty
                                ? Image.network(
                                    logoUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            _buildLogoPlaceholder(colors),
                                  )
                                : _buildLogoPlaceholder(colors),
                          ),
                        ),
                      ),
                      SizedBox(width: 14.w),
                      // Name + Description
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(top: 12.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      station.name,
                                      style: TextStyle(
                                        color: colors.textPrimary,
                                        fontSize: 20.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (station.isActive) ...[
                                    SizedBox(width: 6.w),
                                    Icon(
                                      Icons.verified,
                                      color: AppColors.primary,
                                      size: 18.sp,
                                    ),
                                  ],
                                ],
                              ),
                              if (station.description != null &&
                                  station.description!.isNotEmpty) ...[
                                SizedBox(height: 4.h),
                                Text(
                                  station.description!,
                                  style: TextStyle(
                                    color: colors.textSecondary,
                                    fontSize: 13.sp,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 8.h),

                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Country + Category + Follow button
                      if (station.countryName != null) ...[
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              color: colors.textSecondary,
                              size: 16.sp,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              station.countryName!,
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 13.sp,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4.h),
                      ],
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline,
                            color: colors.textSecondary,
                            size: 16.sp,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            '$categoryLabel Station',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 13.sp,
                            ),
                          ),
                          const Spacer(),
                          // Follow button
                          GestureDetector(
                            onTap: () =>
                                homeController.toggleFollow(station.id),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              padding: EdgeInsets.symmetric(
                                horizontal: 24.w,
                                vertical: 8.h,
                              ),
                              decoration: BoxDecoration(
                                color: station.isFollowing
                                    ? AppColors.primary
                                    : Colors.transparent,
                                border: Border.all(
                                  color: station.isFollowing
                                      ? AppColors.primary
                                      : colors.textSecondary,
                                  width: 1.5,
                                ),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 250),
                                style: TextStyle(
                                  color: station.isFollowing
                                      ? Colors.white
                                      : colors.textPrimary,
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                                child: Text(
                                  station.isFollowing
                                      ? 'Followed'
                                      : 'Follow',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 20.h),

                      // ─── Followers + Message ───
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: colors.border,
                            width: 1,
                          ),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: IntrinsicHeight(
                          child: Builder(
                            builder: (context) {
                              final showMessageIcon = station.category != 'channel' || station.channelType == 'message_chat';
                              return Row(
                                children: [
                                  // Followers
                                  Expanded(
                                    child: Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 14.h),
                                      child: Column(
                                        children: [
                                          Text(
                                            _formatCount(
                                                station.followersCount),
                                            style: TextStyle(
                                              color: colors.textPrimary,
                                              fontSize: 22.sp,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(height: 2.h),
                                          Text(
                                            'Followers',
                                            style: TextStyle(
                                              color: colors.textSecondary,
                                              fontSize: 13.sp,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (showMessageIcon) ...[
                                    // Divider
                                    Container(
                                      width: 1,
                                      color: colors.border,
                                    ),
                                    // Message icon
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          final chatController = Get.find<ChatController>();
                                          chatController.openStationChat(
                                            station.id,
                                            station.name,
                                            station.logo,
                                            station.isActive,
                                          );
                                        },
                                        child: Padding(
                                          padding:
                                              EdgeInsets.symmetric(vertical: 14.h),
                                          child: Icon(
                                            Icons.chat_bubble_outline,
                                            color: colors.textPrimary,
                                            size: 28.sp,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                        ),
                      ),

                      SizedBox(height: 24.h),

                      // ─── Channel Type Sections ───
                      if (station.category.toLowerCase() == 'channel') ...[
                        if (station.channelType?.toLowerCase() == 'challenges')
                          _buildChallengesSection(station, colors),
                        if (station.channelType?.toLowerCase() == 'polls')
                          _buildChannelPollsSection(station, colors),
                        if (station.channelType?.toLowerCase() == 'message_chat')
                          _buildChatSection(station, colors),
                      ],

                      // ─── ON AIR Section (Radio/TV only if live) ───
                      if (station.category.toLowerCase() != 'channel' && station.isLive) ...[
                        Row(
                          children: [
                            Text(
                              'ON AIR',
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Icon(
                              Icons.wifi,
                              color: AppColors.primary,
                              size: 20.sp,
                            ),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(14.w),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: colors.border,
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            'Live now',
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 15.sp,
                            ),
                          ),
                        ),
                        SizedBox(height: 12.h),
                      ],

                      // ─── Polls Section (Radio/TV only) ───
                      if (initialStation.category.toLowerCase() != 'channel')
                        Obx(() {
                        final activePolls = pollController.polls
                            .where((p) => p.stationId == initialStation.id && p.isActive && !p.isExpired)
                            .toList();

                        if (pollController.isLoading.value && activePolls.isEmpty) {
                          return const SizedBox.shrink();
                        }

                        if (activePolls.isEmpty) {
                          return const SizedBox.shrink();
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header
                            Row(
                              children: [
                                Icon(Icons.how_to_vote_outlined, color: AppColors.primary, size: 20.sp),
                                SizedBox(width: 8.w),
                                Text(
                                  'Polls',
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 18.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (activePolls.isNotEmpty) ...[
                                  SizedBox(width: 8.w),
                                  Container(
                                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6.r),
                                    ),
                                    child: Text(
                                      '${activePolls.length} active',
                                      style: TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 11.sp,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            SizedBox(height: 12.h),

                            // Active polls only
                            ...activePolls.map((poll) => _buildPollCard(
                              poll: poll,
                              colors: colors,
                              isActive: true,
                              onVote: (optionIndex) => pollController.votePoll(poll.id, optionIndex),
                              onTap: () => Get.to(() => PollDetailScreen(pollId: poll.id, controllerTag: 'station_polls')),
                            )),

                            SizedBox(height: 24.h),
                          ],
                        );
                      }),

                      // ─── About Us Section (conditional) ───
                      if (station.description != null &&
                          station.description!.isNotEmpty) ...[
                        Row(
                          children: [
                            Text(
                              'About Us',
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Icon(
                              Icons.person_outline,
                              color: AppColors.primary,
                              size: 20.sp,
                            ),
                          ],
                        ),
                        SizedBox(height: 12.h),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(16.w),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: colors.border,
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            station.description!,
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 14.sp,
                              height: 1.6,
                            ),
                          ),
                        ),
                        SizedBox(height: 40.h),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  void _showFullscreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black87,
        pageBuilder: (context, animation, secondaryAnimation) {
          return GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: Stack(
                children: [
                  Center(
                    child: InteractiveViewer(
                      minScale: 0.5,
                      maxScale: 4.0,
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                          Icons.broken_image,
                          color: Colors.white54,
                          size: 64,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 16,
                    left: 16,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 250),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  Widget _buildPollCard({
    required dynamic poll,
    required AppColorScheme colors,
    required bool isActive,
    required Function(int)? onVote,
    required VoidCallback onTap,
  }) {
    final pollModel = poll as PollModel;
    final hasVoted = pollModel.isVotedByMe;

    return GestureDetector(
      onTap: onTap,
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
            // Status badge + Question
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: isActive
                        ? Colors.green.withOpacity(0.1)
                        : Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    isActive ? 'ACTIVE' : 'COMPLETED',
                    style: TextStyle(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      color: isActive ? Colors.green[700] : Colors.grey[600],
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    poll.question,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),

            // Options as distinct buttons
            ...List.generate(poll.options.length, (index) {
              final option = poll.options[index];
              final optionLabel = _getOptionLabel(option);
              final optionImg = _getOptionImage(option);
              final optionVotes = _getOptionVotes(option);
              final pct = poll.totalVotes > 0
                  ? (optionVotes / poll.totalVotes * 100).round()
                  : 0;
              return Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: (isActive && onVote != null && !hasVoted)
                        ? () => onVote(index)
                        : null,
                    borderRadius: BorderRadius.circular(10.r),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                      decoration: BoxDecoration(
                        color: hasVoted
                            ? AppColors.primary.withOpacity(0.08)
                            : colors.background,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: hasVoted
                              ? AppColors.primary.withOpacity(0.4)
                              : colors.border.withOpacity(0.6),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    if (hasVoted) ...[
                                      Icon(
                                        Icons.check_circle,
                                        size: 14.r,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(width: 6.w),
                                    ],
                                    Flexible(
                                      child: Text(
                                        optionLabel,
                                        style: TextStyle(
                                          fontSize: 12.sp,
                                          fontWeight: hasVoted ? FontWeight.w600 : FontWeight.w500,
                                          color: colors.textPrimary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (optionImg != null && optionImg.isNotEmpty) ...[
                                      SizedBox(width: 4.w),
                                      Icon(
                                        Icons.image_outlined,
                                        size: 14.r,
                                        color: AppColors.primary,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Text(
                                '$pct%',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 6.h),
                          LinearProgressIndicator(
                            value: poll.totalVotes > 0
                                ? optionVotes / poll.totalVotes
                                : 0,
                            backgroundColor: colors.border.withOpacity(0.3),
                            color: AppColors.primary,
                            minHeight: 6.h,
                            borderRadius: BorderRadius.circular(3.r),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),

            SizedBox(height: 4.h),

            // Footer
            Row(
              children: [
                Icon(Icons.how_to_vote_outlined, size: 14, color: colors.textSecondary),
                SizedBox(width: 4.w),
                Text(
                  '${poll.totalVotes} votes',
                  style: TextStyle(fontSize: 11.sp, color: colors.textSecondary),
                ),
                const Spacer(),
                if (hasVoted)
                  Row(
                    children: [
                      Icon(Icons.check_circle, size: 12, color: AppColors.primary),
                      SizedBox(width: 4.w),
                      Text(
                        'Voted',
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    'Tap to vote',
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                SizedBox(width: 6.w),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    border: Border.all(color: AppColors.primary, width: 1),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Icon(
                    Icons.open_in_new_rounded,
                    size: 12.sp,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverPlaceholder(AppColorScheme colors) {
    return Container(
      color: colors.surface,
      child: Center(
        child: Icon(
          Icons.radio,
          color: colors.textSecondary,
          size: 48.sp,
        ),
      ),
    );
  }

  Widget _buildLogoPlaceholder(AppColorScheme colors) {
    return Container(
      color: colors.surface,
      child: Center(
        child: Icon(
          Icons.radio,
          color: colors.textSecondary,
          size: 36.sp,
        ),
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return count.toString();
  }

  // ─── Channel Type Sections ───────────────────────────────────────────────

  Widget _buildChallengesSection(StationModel station, AppColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.emoji_events_outlined, color: AppColors.primary, size: 20.sp),
            SizedBox(width: 8.w),
            Text(
              'Challenges',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        GestureDetector(
          onTap: () => Get.to(() => ChallengeListScreen(stationId: station.id, stationName: station.name)),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.play_circle_outline, color: AppColors.primary, size: 24.sp),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'View Active Challenges',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'Participate in quizzes and games',
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.textSecondary, size: 20.sp),
              ],
            ),
          ),
        ),
        SizedBox(height: 24.h),
      ],
    );
  }

  Widget _buildChannelPollsSection(StationModel station, AppColorScheme colors) {
    final channelPollController = Get.isRegistered<ChannelPollController>(tag: 'station_channel_polls')
        ? Get.find<ChannelPollController>(tag: 'station_channel_polls')
        : (Get.isRegistered<ChannelPollController>()
            ? Get.find<ChannelPollController>()
            : Get.put(ChannelPollController()));

    return Obx(() {
      final polls = channelPollController.polls;
      final isLoading = channelPollController.isLoading.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.how_to_vote_outlined, color: AppColors.primary, size: 20.sp),
                  SizedBox(width: 8.w),
                  Text(
                    'Polls / Vote',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              if (polls.isNotEmpty)
                GestureDetector(
                  onTap: () => Get.to(() => ChannelPollListScreen(stationId: station.id, stationName: station.name)),
                  child: Text(
                    'View All',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 12.h),

          if (isLoading && polls.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 24.h),
              child: Center(
                child: SizedBox(
                  width: 24.w,
                  height: 24.w,
                  child: CircularProgressIndicator(strokeWidth: 2.w, color: AppColors.primary),
                ),
              ),
            )
          else if (polls.isEmpty)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                children: [
                  Icon(Icons.poll_outlined, color: colors.textSecondary, size: 32.sp),
                  SizedBox(height: 8.h),
                  Text(
                    'No active polls right now',
                    style: TextStyle(color: colors.textSecondary, fontSize: 13.sp),
                  ),
                ],
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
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
                                color: isActive ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                              child: Text(
                                poll.status.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w700,
                                  color: isActive ? Colors.green[700] : Colors.grey[600],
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
                                poll.billingMode == 'credits' ? '${poll.creditCost} CREDITS' : 'FREE',
                                style: TextStyle(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Icon(Icons.chevron_right, color: colors.textSecondary, size: 18.sp),
                          ],
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          poll.title,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.bold,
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
                            Icon(Icons.category_outlined, size: 14.sp, color: AppColors.primary),
                            SizedBox(width: 4.w),
                            Text(
                              '${poll.categories.length} Categories',
                              style: TextStyle(fontSize: 11.sp, color: colors.textSecondary),
                            ),
                            SizedBox(width: 16.w),
                            Icon(Icons.bar_chart_rounded, size: 14.sp, color: AppColors.primary),
                            SizedBox(width: 4.w),
                            Text(
                              '${poll.totalVotes} Total Votes',
                              style: TextStyle(fontSize: 11.sp, color: colors.textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

          SizedBox(height: 24.h),
        ],
      );
    });
  }

  Widget _buildChatSection(StationModel station, AppColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.chat_bubble_outline, color: AppColors.primary, size: 20.sp),
            SizedBox(width: 8.w),
            Text(
              'Message / Chat',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        GestureDetector(
          onTap: () {
            final chatController = Get.find<ChatController>();
            chatController.openStationChat(
              station.id,
              station.name,
              station.logo,
              station.isActive,
            );
          },
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.chat_outlined, color: AppColors.primary, size: 24.sp),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Start Chatting',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'Send a message directly to the Channel Admin',
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.textSecondary, size: 20.sp),
              ],
            ),
          ),
        ),
        SizedBox(height: 24.h),
      ],
    );
  }
}

String _getOptionLabel(dynamic opt) {
  if (opt == null) return '';
  if (opt is PollOption) return opt.label;
  if (opt is Map) return opt['label']?.toString() ?? '';
  try { return (opt as dynamic).label?.toString() ?? ''; } catch (_) { return ''; }
}

String? _getOptionImage(dynamic opt) {
  if (opt == null) return null;
  if (opt is PollOption) return opt.imageUrl;
  if (opt is Map) return (opt['imageUrl'] ?? opt['image'])?.toString();
  try { return (opt as dynamic).imageUrl?.toString() ?? (opt as dynamic).image?.toString(); } catch (_) { return null; }
}

int _getOptionVotes(dynamic opt) {
  if (opt == null) return 0;
  if (opt is PollOption) return opt.votes;
  if (opt is Map) return (opt['votes'] as num?)?.toInt() ?? 0;
  try { return ((opt as dynamic).votes as num).toInt(); } catch (_) { return 0; }
}
