import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/core/models/poll_model.dart';
import 'package:studiopass/core/utils/station_status_link.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/features/poll/controllers/poll_controller.dart';
import 'package:studiopass/features/poll/screens/poll_detail_screen.dart';
import 'package:studiopass/features/challenge/screens/challenge_list_screen.dart';
import 'package:studiopass/features/challenge/widgets/station_challenges_preview.dart';
import 'package:studiopass/features/channel_poll/controllers/channel_poll_controller.dart';
import 'package:studiopass/features/channel_poll/screens/channel_poll_list_screen.dart';
import 'package:studiopass/features/channel_poll/screens/category_detail_screen.dart';
import 'package:studiopass/features/channel_poll/screens/poll_result_screen.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/features/station/widgets/station_schedule_section.dart';

/// VA1 station profile (client `main.station`): full-bleed cover, logo ring overlapping it,
/// name + heart counter, dark "on air" card, gradient Message button, then our own sections
/// (polls, channel sections, about) as glass cards.
class StationDetailScreen extends StatelessWidget {
  const StationDetailScreen({super.key});

  // Client `--paper` (page) colours: the station page uses paper, not the tinted app page.
  static const _paperLight = Colors.white;
  static const _paperDark = Color(0xFF090C0E);

  @override
  Widget build(BuildContext context) {
    final initialStation = Get.arguments as StationModel?;
    if (initialStation == null) {
      return const Scaffold(body: Center(child: Text('Station not found')));
    }
    final colors = AppColorScheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paper = dark ? _paperDark : _paperLight;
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

    final topInset = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Status bar sits on the cover photo: light icons in both themes.
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: paper,
        body: CustomPaint(
          painter: _StationGlowPainter(paper: paper),
          child: Obx(() {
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
            final category = station.category.toLowerCase();
            final isChannel = category == 'channel';
            final showMessage = station.category != 'channel' || station.channelType == 'message_chat';
            final subtitle = [
              _typeLabel(station.category),
              if (station.countryName != null && station.countryName!.isNotEmpty) station.countryName!,
            ].join(' · ');

            void openChat() {
              final chatController = Get.find<ChatController>();
              chatController.openStationChat(
                station.id,
                station.name,
                station.logo,
                station.isActive,
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                // Parallel — was 3 sequential awaits (3× RTT)
                await Future.wait([
                  homeController.fetchRadios(),
                  homeController.fetchTVs(),
                  homeController.fetchChannels(),
                ]);
              },
              edgeOffset: topInset,
              color: AppColors.primary,
              backgroundColor: colors.surface,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Center(
                  child: ConstrainedBox(
                    // Client: `.station section>.cover5,.pad5{max-width:620px}`
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ─── Cover (client .cover5) ───
                        _Cover(
                          height: 210.w + topInset,
                          topInset: topInset,
                          coverUrl: coverUrl,
                          logoUrl: logoUrl,
                          category: category,
                          onTap: coverUrl.isNotEmpty ? () => _showFullscreenImage(context, coverUrl) : null,
                        ),

                        Padding(
                          padding: EdgeInsets.fromLTRB(19.w, 10.w, 19.w, 18.h),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // ─── Identity row (client .id5) ───
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  _LogoRing(
                                    stationId: station.id,
                                    logoUrl: logoUrl,
                                    category: category,
                                    paper: paper,
                                    onFallbackTap: logoUrl.isNotEmpty
                                        ? () => _showFullscreenImage(context, logoUrl)
                                        : null,
                                  ),
                                  SizedBox(width: 13.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                station.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontFamily: AppFonts.display,
                                                  color: colors.textPrimary,
                                                  fontSize: 26.sp,
                                                  height: 1.08,
                                                  letterSpacing: -1,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            if (station.isActive) ...[
                                              SizedBox(width: 6.w),
                                              Icon(Icons.verified, color: AppColors.primary, size: 19.sp),
                                            ],
                                          ],
                                        ),
                                        SizedBox(height: 4.h),
                                        Text(
                                          subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: colors.textSecondary,
                                            fontSize: 13.sp,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 10.w),
                                  // ─── Heart + followers counter (client .counter) ───
                                  _FollowCounter(
                                    following: station.isFollowing,
                                    label: _formatCount(station.followersCount),
                                    onTap: () => homeController.toggleFollow(station.id),
                                  ),
                                ],
                              ),

                              // ─── On air card (client .on5), radio/TV only ───
                              if (!isChannel) ...[
                                SizedBox(height: 18.h),
                                _OnAirCard(
                                  isLive: station.isLive,
                                  showName: station.currentShowName,
                                  category: category,
                                  messagesOpen: showMessage,
                                ),
                              ],

                              // ─── Message main button (client .primary.full) ───
                              if (showMessage) ...[
                                SizedBox(height: isChannel ? 16.h : 13.h),
                                _MessageButton(onTap: openChat),
                              ] else
                                SizedBox(height: 14.h),

                              SizedBox(height: 10.h),
                              Text(
                                '${_formatCount(station.followersCount)} StudioPass ${station.followersCount == 1 ? 'follower' : 'followers'}',
                                style: TextStyle(color: colors.textSecondary, fontSize: 13.sp),
                              ),
                              SizedBox(height: 24.h),

                              // ─── Channel Type Sections ───
                              if (isChannel) ...[
                                if (station.channelType?.toLowerCase() == 'challenges')
                                  _buildChallengesSection(context, station, colors),
                                if (station.channelType?.toLowerCase() == 'polls')
                                  _buildChannelPollsSection(station, colors),
                                if (station.channelType?.toLowerCase() == 'message_chat')
                                  _buildChatSection(context, station, colors, openChat),
                              ],

                              // ─── Polls Section (Radio/TV only) ───
                              if (initialStation.category.toLowerCase() != 'channel')
                                Obx(() {
                                  final activePolls = pollController.polls
                                      .where((p) => p.stationId == initialStation.id && p.isActive && !p.isExpired)
                                      .toList();

                                  if (activePolls.isEmpty) {
                                    return const SizedBox.shrink();
                                  }

                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _sectionTitle(
                                        colors,
                                        'Polls',
                                        trailing: Container(
                                          padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                                          decoration: BoxDecoration(
                                            color: colors.chip,
                                            borderRadius: BorderRadius.circular(20.r),
                                          ),
                                          child: Text(
                                            '${activePolls.length} active',
                                            style: TextStyle(
                                              color: colors.chipText,
                                              fontSize: 12.sp,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: 12.h),

                                      // Active polls only
                                      ...activePolls.map((poll) => _buildPollCard(
                                            context: context,
                                            poll: poll,
                                            colors: colors,
                                            isActive: true,
                                            onVote: (optionIndex) => pollController.votePoll(poll.id, optionIndex),
                                            onTap: () => Get.to(() => PollDetailScreen(pollId: poll.id, controllerTag: 'station_polls')),
                                          )),

                                      SizedBox(height: 18.h),
                                    ],
                                  );
                                }),

                              // ─── Weekly schedule, radio/TV only ───
                              if (!isChannel)
                                StationScheduleSection(
                                  key: ValueKey('schedule-${station.id}'),
                                  stationId: station.id,
                                  title: _sectionTitle(colors, 'Schedule'),
                                ),

                              // ─── About Us Section (conditional) ───
                              if (station.description != null && station.description!.isNotEmpty) ...[
                                _sectionTitle(colors, 'About'),
                                SizedBox(height: 12.h),
                                Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.all(16.w),
                                  decoration: vaGlass(context, radius: 20),
                                  child: Text(
                                    station.description!,
                                    style: TextStyle(
                                      color: colors.textPrimary,
                                      fontSize: 14.sp,
                                      height: 1.55,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 24.h),
                              ],

                              // ─── Website and social links ───
                              if (station.hasLinks) ...[
                                _sectionTitle(colors, 'Links'),
                                SizedBox(height: 12.h),
                                for (final link in <(IconData, String, String?)>[
                                  (LucideIcons.globe, 'Website', station.website),
                                  (LucideIcons.thumbsUp, 'Facebook', station.facebookUrl),
                                  (LucideIcons.camera, 'Instagram', station.instagramUrl),
                                ])
                                  if (link.$3 != null && link.$3!.isNotEmpty)
                                    Padding(
                                      padding: EdgeInsets.only(bottom: 10.h),
                                      child: _glassRow(
                                        context: context,
                                        colors: colors,
                                        icon: link.$1,
                                        title: link.$2,
                                        subtitle: link.$3!.replaceFirst(RegExp(r'^https?://(www\.)?'), ''),
                                        onTap: () {
                                          Clipboard.setData(ClipboardData(text: link.$3!));
                                          Get.snackbar('Link copied', link.$3!,
                                              snackPosition: SnackPosition.BOTTOM,
                                              duration: const Duration(seconds: 2),
                                              margin: EdgeInsets.all(12.w));
                                        },
                                      ),
                                    ),
                                SizedBox(height: 14.h),
                              ],
                              SizedBox(height: MediaQuery.of(context).padding.bottom),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  /// Client subtitle: "Radio station · Uganda", "TV station", "Channel".
  static String _typeLabel(String category) {
    switch (category.toLowerCase()) {
      case 'radio':
        return 'Radio station';
      case 'tv':
        return 'TV station';
      case 'channel':
        return 'Channel';
      default:
        if (category.isEmpty) return 'Station';
        return '${category[0].toUpperCase()}${category.substring(1)} station';
    }
  }

  /// Client `.station h2` (Space Grotesk 20, no marker bar) with optional right side.
  Widget _sectionTitle(AppColorScheme colors, String text, {Widget? trailing}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontSize: 20.sp,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: colors.textPrimary,
            ),
          ),
        ),
        ?trailing,
      ],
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
                      child: AppNetworkImage(
                        url: imageUrl,
                        fit: BoxFit.contain,
                        fallback: const Icon(LucideIcons.imageOff, color: Colors.white54, size: 64),
                      ),
                    ),
                  ),
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 12,
                    left: 16,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: _GlassRoundButton(icon: LucideIcons.x, size: 40.w),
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
    required BuildContext context,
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
        padding: EdgeInsets.all(16.w),
        decoration: vaGlass(context, radius: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status badge + Question
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Badge(text: isActive ? 'ACTIVE' : 'COMPLETED', active: isActive),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    poll.question,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w500,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),

            // Options as distinct buttons
            ...List.generate(poll.options.length, (index) {
              final option = poll.options[index];
              final optionLabel = _getOptionLabel(option);
              final optionImg = _getOptionImage(option);
              final optionVotes = _getOptionVotes(option);
              final pct = poll.totalVotes > 0 ? (optionVotes / poll.totalVotes * 100).round() : 0;
              return Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: (isActive && onVote != null && !hasVoted) ? () => onVote(index) : null,
                    borderRadius: BorderRadius.circular(14.r),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                      decoration: BoxDecoration(
                        color: hasVoted ? AppColors.primary.withValues(alpha: 0.10) : colors.inputBackground,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: hasVoted ? AppColors.primary.withValues(alpha: 0.4) : colors.cardBorder,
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
                                      Icon(LucideIcons.circleCheck, size: 14.r, color: colors.accentText),
                                      SizedBox(width: 6.w),
                                    ],
                                    Flexible(
                                      child: Text(
                                        optionLabel,
                                        style: TextStyle(
                                          fontSize: 13.sp,
                                          fontWeight: FontWeight.w500,
                                          color: colors.textPrimary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (optionImg != null && optionImg.isNotEmpty) ...[
                                      SizedBox(width: 4.w),
                                      Icon(LucideIcons.image, size: 14.r, color: colors.accentText),
                                    ],
                                  ],
                                ),
                              ),
                              Text(
                                '$pct%',
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w600,
                                  color: colors.accentText,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 7.h),
                          LinearProgressIndicator(
                            value: poll.totalVotes > 0 ? optionVotes / poll.totalVotes : 0,
                            backgroundColor: colors.border.withValues(alpha: 0.5),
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
                Icon(LucideIcons.vote, size: 14.sp, color: colors.textSecondary),
                SizedBox(width: 5.w),
                Text(
                  '${poll.totalVotes} votes',
                  style: TextStyle(fontSize: 12.sp, color: colors.textSecondary),
                ),
                const Spacer(),
                if (hasVoted)
                  Row(
                    children: [
                      Icon(LucideIcons.circleCheck, size: 13.sp, color: colors.accentText),
                      SizedBox(width: 4.w),
                      Text(
                        'Voted',
                        style: TextStyle(fontSize: 12.sp, color: colors.accentText, fontWeight: FontWeight.w500),
                      ),
                    ],
                  )
                else
                  Text(
                    'Tap to vote',
                    style: TextStyle(fontSize: 12.sp, color: colors.accentText, fontWeight: FontWeight.w500),
                  ),
                SizedBox(width: 8.w),
                Container(
                  width: 26.w,
                  height: 26.w,
                  decoration: vaIconTile(context),
                  child: Icon(LucideIcons.arrowUpRight, size: 14.sp, color: colors.accentText),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// D4: the station page shows the full follower number, e.g. 12,480
  String _formatCount(int count) {
    final digits = count.toString();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }

  // ─── Channel Type Sections ───────────────────────────────────────────────

  /// Glass row with a soft icon tile, title, subtitle and chevron (client `.row`).
  Widget _glassRow({
    required BuildContext context,
    required AppColorScheme colors,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Ink(
          decoration: vaGlass(context, radius: 20),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
          child: Row(
            children: [
              Container(
                width: 42.w,
                height: 42.w,
                decoration: vaIconTile(context),
                child: Icon(icon, color: colors.accentText, size: 20.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(color: colors.textPrimary, fontSize: 15.sp, fontWeight: FontWeight.w500),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitle,
                      style: TextStyle(color: colors.textSecondary, fontSize: 13.sp),
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.chevronRight, color: colors.textSecondary, size: 20.sp),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChallengesSection(BuildContext context, StationModel station, AppColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          colors,
          'Challenges',
          trailing: GestureDetector(
            onTap: () => Get.to(() => ChallengeListScreen(stationId: station.id, stationName: station.name)),
            child: Text(
              'See all',
              style: TextStyle(color: colors.accentText, fontSize: 14.sp, fontWeight: FontWeight.w500),
            ),
          ),
        ),
        SizedBox(height: 12.h),
        StationChallengesPreview(stationId: station.id, stationName: station.name),
        SizedBox(height: 10.h),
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

      return Builder(builder: (context) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(
              colors,
              'Polls / Vote',
              trailing: polls.isNotEmpty
                  ? GestureDetector(
                      onTap: () => Get.to(() => ChannelPollListScreen(stationId: station.id, stationName: station.name)),
                      child: Text(
                        'See all',
                        style: TextStyle(color: colors.accentText, fontSize: 14.sp, fontWeight: FontWeight.w500),
                      ),
                    )
                  : null,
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
                padding: EdgeInsets.all(18.w),
                decoration: vaGlass(context, radius: 20),
                child: Column(
                  children: [
                    Container(
                      width: 44.w,
                      height: 44.w,
                      decoration: vaIconTile(context),
                      child: Icon(LucideIcons.vote, color: colors.accentText, size: 21.sp),
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      'No active polls right now',
                      style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
                    ),
                  ],
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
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
                      padding: EdgeInsets.all(16.w),
                      decoration: vaGlass(context, radius: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _Badge(text: poll.status.toUpperCase(), active: isActive),
                              SizedBox(width: 8.w),
                              _Badge(
                                text: poll.billingMode == 'credits' ? '${poll.creditCost} CREDITS' : 'FREE',
                                active: false,
                                accent: true,
                              ),
                              const Spacer(),
                              Icon(LucideIcons.chevronRight, color: colors.textSecondary, size: 18.sp),
                            ],
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            poll.title,
                            style: TextStyle(
                              fontFamily: AppFonts.display,
                              fontSize: 17.sp,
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
                              style: TextStyle(fontSize: 13.sp, color: colors.textSecondary),
                            ),
                          ],
                          SizedBox(height: 10.h),
                          Row(
                            children: [
                              Icon(LucideIcons.layoutGrid, size: 14.sp, color: colors.accentText),
                              SizedBox(width: 5.w),
                              Text(
                                '${poll.categories.length} Categories',
                                style: TextStyle(fontSize: 12.sp, color: colors.textSecondary),
                              ),
                              SizedBox(width: 16.w),
                              Icon(LucideIcons.chartColumn, size: 14.sp, color: colors.accentText),
                              SizedBox(width: 5.w),
                              Text(
                                '${poll.totalVotes} Total Votes',
                                style: TextStyle(fontSize: 12.sp, color: colors.textSecondary),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

            SizedBox(height: 18.h),
          ],
        );
      });
    });
  }

  Widget _buildChatSection(BuildContext context, StationModel station, AppColorScheme colors, VoidCallback openChat) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(colors, 'Message / Chat'),
        SizedBox(height: 12.h),
        _glassRow(
          context: context,
          colors: colors,
          icon: LucideIcons.messageCircle,
          title: 'Start Chatting',
          subtitle: 'Send a message directly to the Channel Admin',
          onTap: openChat,
        ),
        SizedBox(height: 24.h),
      ],
    );
  }
}

// ─── Page background (client b27 `main.station`) ─────────────────────────────

/// Paper with one soft blue glow: `radial-gradient(ellipse at 10% 25%, #399BE81F, transparent 72%)`.
/// The ellipse is the CSS default (farthest corner), painted on the screen, not the scroll content.
class _StationGlowPainter extends CustomPainter {
  final Color paper;

  const _StationGlowPainter({required this.paper});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = paper);
    final center = Offset(size.width * 0.10, size.height * 0.25);
    // farthest-corner ellipse keeps the box ratio: radii = distance to the far corner × √2
    final rx = size.width * 0.90 * math.sqrt2;
    final ry = size.height * 0.75 * math.sqrt2;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1, ry / rx);
    final rect = Rect.fromCircle(center: Offset.zero, radius: rx);
    const glow = Color(0x1F399BE8);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [glow, glow.withValues(alpha: 0)],
          stops: const [0, 0.72],
        ).createShader(rect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StationGlowPainter oldDelegate) => oldDelegate.paper != paper;
}

// ─── Cover (client .cover5) ─────────────────────────────────────────────────

class _Cover extends StatelessWidget {
  final double height;
  final double topInset;
  final String coverUrl;
  final String logoUrl;
  final String category;
  final VoidCallback? onTap;

  const _Cover({
    required this.height,
    required this.topInset,
    required this.coverUrl,
    required this.logoUrl,
    required this.category,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = _CoverFallback(logoUrl: logoUrl, category: category);
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: onTap,
            child: ColoredBox(
              color: const Color(0xFF101F30),
              child: coverUrl.isNotEmpty
                  ? AppNetworkImage(url: coverUrl, fit: BoxFit.cover, fallback: fallback)
                  : fallback,
            ),
          ),
          // Client `.cover5:after`: soft dark top (back button + status bar) and a light shade at
          // the bottom edge. The top is a little stronger here because a real status bar sits on it.
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: const [Color(0x66090C24), Color(0x00090C24), Color(0x00060E1B), Color(0x55060E1B)],
                  stops: [0, ((topInset + 60.w) / height).clamp(0.2, 0.5), 0.82, 1],
                ),
              ),
            ),
          ),
          Positioned(
            left: 16.w,
            top: topInset + 12.w,
            child: GestureDetector(
              onTap: () => Get.back(),
              behavior: HitTestBehavior.opaque,
              child: Semantics(
                button: true,
                label: 'Back',
                child: _GlassRoundButton(icon: LucideIcons.arrowLeft, size: 36.w),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// No cover photo: brand navy-to-blue with soft pink and orange glows and the logo (or a large
/// faint radio/TV mark) blown up and blurred behind.
class _CoverFallback extends StatelessWidget {
  final String logoUrl;
  final String category;

  const _CoverFallback({required this.logoUrl, required this.category});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0B2A4A), Color(0xFF0A4F7C), Color(0xFF0080AF)],
            ),
          ),
        ),
        if (logoUrl.isNotEmpty)
          Opacity(
            opacity: 0.45,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: AppNetworkImage(url: logoUrl, fit: BoxFit.cover, fallback: const SizedBox.shrink()),
            ),
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-0.9, 0.9),
              radius: 0.9,
              colors: [Color(0x66FF2673), Color(0x00FF2673)],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(1.0, -0.6),
              radius: 0.8,
              colors: [Color(0x55FF882F), Color(0x00FF882F)],
            ),
          ),
        ),
        Positioned(
          right: -18.w,
          bottom: -26.w,
          child: Icon(
            category == 'tv' ? LucideIcons.tv : LucideIcons.radio,
            size: 190.w,
            color: Colors.white.withValues(alpha: 0.10),
          ),
        ),
      ],
    );
  }
}

/// Client `.cover5 .round`: #0911248C glass circle with a 12 px blur, white line icon.
class _GlassRoundButton extends StatelessWidget {
  final IconData icon;
  final double size;

  const _GlassRoundButton({required this.icon, required this.size});

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: size,
          height: size,
          color: const Color(0x8C091124),
          alignment: Alignment.center,
          child: Icon(icon, color: Colors.white, size: size * 0.52),
        ),
      ),
    );
  }
}

// ─── Logo ring (client .ring5) ───────────────────────────────────────────────

/// 78 px circle overlapping the cover by 30 px: fire ring (3 px) while a status is unseen,
/// grey once seen, plain paper without a status; 3 px paper gap and a 4 px paper outline.
/// Tap opens the station's status like the Home rows; without a status it shows the logo.
class _LogoRing extends StatelessWidget {
  final String stationId;
  final String logoUrl;
  final String category;
  final Color paper;
  final VoidCallback? onFallbackTap;

  const _LogoRing({
    required this.stationId,
    required this.logoUrl,
    required this.category,
    required this.paper,
    this.onFallbackTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final size = 78.w;
    final overlap = 30.w;
    final placeholder = Container(
      color: colors.inputBackground,
      alignment: Alignment.center,
      child: Icon(category == 'tv' ? LucideIcons.tv : LucideIcons.radio, color: colors.textSecondary, size: 30.w),
    );

    return SizedBox(
      width: size,
      height: size - overlap,
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        minHeight: size,
        maxHeight: size,
        child: Obx(() {
          final statuses = StationStatusLink.find(stationId);
          final hasStatus = statuses != null;
          final unseen = statuses?.hasUnviewed ?? false;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (hasStatus && StationStatusLink.open(stationId)) return;
              onFallbackTap?.call();
            },
            child: Container(
              width: size,
              height: size,
              padding: EdgeInsets.all(3.w),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: hasStatus && unseen
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFF882F), Color(0xFFFF2673)],
                      )
                    : null,
                color: hasStatus && unseen ? null : (hasStatus ? colors.textSecondary.withValues(alpha: 0.4) : paper),
                boxShadow: [BoxShadow(color: paper, spreadRadius: 4.w)],
              ),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: paper,
                  border: Border.all(color: paper, width: 3.w),
                ),
                child: ClipOval(
                  child: logoUrl.isNotEmpty
                      ? AppNetworkImage(url: logoUrl, fit: BoxFit.cover, fallback: placeholder)
                      : placeholder,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─── Heart counter (client .id5 .counter) ────────────────────────────────────

class _FollowCounter extends StatefulWidget {
  final bool following;
  final String label;
  final VoidCallback onTap;

  const _FollowCounter({required this.following, required this.label, required this.onTap});

  @override
  State<_FollowCounter> createState() => _FollowCounterState();
}

class _FollowCounterState extends State<_FollowCounter> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Client: background var(--s); heart #D82352 (light) / #FF456E (dark); liked = filled #FF476A
    final bg = dark ? const Color(0xFF1B2024) : const Color(0xFFF0F6FA);
    final heartColor = widget.following
        ? const Color(0xFFFF476A)
        : (dark ? const Color(0xFFFF456E) : const Color(0xFFD82352));
    return Semantics(
      button: true,
      toggled: widget.following,
      label: 'StudioPass followers',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            constraints: BoxConstraints(minHeight: 44.h),
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(22.r)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    widget.following ? Icons.favorite : LucideIcons.heart,
                    key: ValueKey(widget.following),
                    color: heartColor,
                    size: 18.sp,
                  ),
                ),
                SizedBox(width: 6.w),
                Text(
                  widget.label,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── On air card (client .on5) ───────────────────────────────────────────────

class _OnAirCard extends StatelessWidget {
  final bool isLive;
  final String? showName;
  final String category;
  final bool messagesOpen;

  const _OnAirCard({
    required this.isLive,
    required this.showName,
    required this.category,
    required this.messagesOpen,
  });

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    final title = isLive
        ? ((showName != null && showName!.trim().isNotEmpty) ? showName!.trim() : 'Live now')
        : 'Off air';
    final sub = isLive ? 'On air now' : (messagesOpen ? 'Messages are open' : 'Check back soon');
    final narrow = MediaQuery.of(context).size.width < 355;

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18.r),
        // Client: dark 108deg #311A32 -> #142139, light 100deg #411F39 -> #142139
        gradient: LinearGradient(
          begin: Alignment(-1, light ? -0.18 : -0.32),
          end: Alignment(1, light ? 0.18 : 0.32),
          colors: light
              ? const [Color(0xFF411F39), Color(0xFF142139)]
              : const [Color(0xFF311A32), Color(0xFF142139)],
        ),
      ),
      child: Row(
        children: [
          if (isLive)
            const _LiveBadge()
          else
            Icon(category == 'tv' ? LucideIcons.tv : LucideIcons.radio, color: Colors.white, size: 22.sp),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    color: Colors.white,
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: light ? Colors.white : const Color(0xFFD1C8DC),
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ),
          if (isLive && !narrow) ...[
            SizedBox(width: 12.w),
            const _WaveBars(),
          ],
        ],
      ),
    );
  }
}

/// Client `.on5 .live`: fire gradient, white dot, 10 px caps with 1 px tracking.
class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 5.h),
      decoration: BoxDecoration(
        gradient: AppColors.fireGradient,
        borderRadius: BorderRadius.circular(7.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6.w,
            height: 6.w,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          ),
          SizedBox(width: 5.w),
          Text(
            'LIVE',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10.sp,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Client `bars(14)` in the on-air card: 3 px bars, first seven orange #FF914A, rest pink
/// #FF6984, bouncing between 25% and 115% height (`sound8 .56s alternate`, staggered).
class _WaveBars extends StatefulWidget {
  const _WaveBars();

  @override
  State<_WaveBars> createState() => _WaveBarsState();
}

class _WaveBarsState extends State<_WaveBars> with SingleTickerProviderStateMixin {
  static const _count = 14;
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1120));

  // Same heights as the client: 4 + |sin(j*45) * cos(j*.29)| * 23
  static final List<double> _heights = List.generate(
    _count,
    (j) => 4 + (math.sin(j * 45) * math.cos(j * .29)).abs() * 23,
  );

  // CSS delays by nth-child (1-based): 5n -.5s, 3n -.18s, 2n -.38s, as a fraction of the 1.12 s cycle
  static double _phase(int j) {
    final n = j + 1;
    if (n % 5 == 0) return 0.5 / 1.12;
    if (n % 3 == 0) return 0.18 / 1.12;
    if (n % 2 == 0) return 0.38 / 1.12;
    return 0;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
      _c.value = 0.5;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32.w,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(_count, (j) {
              final t = (_c.value + _phase(j)) % 1;
              final tri = t < 0.5 ? t * 2 : (1 - t) * 2;
              final scale = 0.25 + 0.9 * Curves.easeInOut.transform(tri);
              return Padding(
                padding: EdgeInsets.only(left: j == 0 ? 0 : 2.w),
                child: Container(
                  width: 3.w,
                  height: _heights[j].w * scale,
                  decoration: BoxDecoration(
                    color: j < 7 ? const Color(0xFFFF914A) : const Color(0xFFFF6984),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

// ─── Message button (client main button.primary.full) ────────────────────────

class _MessageButton extends StatelessWidget {
  final VoidCallback onTap;

  const _MessageButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24.r);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: AppColors.ctaGradient,
        boxShadow: const [BoxShadow(color: Color(0x23EE3753), blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: SizedBox(
            height: 46.h,
            child: LayoutBuilder(
              builder: (context, box) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(LucideIcons.messageCircle, color: Colors.white, size: 20.sp),
                        SizedBox(width: 8.w),
                        Text(
                          'Message',
                          style: TextStyle(color: Colors.white, fontSize: 15.sp, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                    // Client accent: 3 px orange-pink line, min(24%, 36px) wide, 3 px from the bottom
                    Positioned(
                      bottom: 3.h,
                      child: Container(
                        width: math.min(box.maxWidth * 0.24, 36.w),
                        height: 3,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          gradient: const LinearGradient(colors: [Color(0xFFFF9B31), Color(0xFFFF2E79)]),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Small badge used on poll cards ──────────────────────────────────────────

class _Badge extends StatelessWidget {
  final String text;
  final bool active;
  final bool accent;

  const _Badge({required this.text, required this.active, this.accent = false});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final Color bg;
    final Color fg;
    if (accent) {
      bg = colors.chip;
      fg = colors.chipText;
    } else if (active) {
      bg = dark ? const Color(0xFF12301F) : const Color(0xFFE3F7EA);
      fg = dark ? const Color(0xFF5EDB8E) : const Color(0xFF13804A);
    } else {
      bg = colors.inputBackground;
      fg = colors.textSecondary;
    }
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7.r)),
      child: Text(
        text,
        style: TextStyle(fontSize: 10.sp, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: fg),
      ),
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
