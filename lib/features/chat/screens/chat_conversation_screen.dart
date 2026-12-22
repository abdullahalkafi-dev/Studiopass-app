import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/config/app_features.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/chat_style.dart';
import 'package:studiopass/core/services/show_service.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/custom_progress_dialog.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/features/call/controllers/call_controller.dart';
import 'package:studiopass/features/call/widgets/call_bar.dart';
import 'package:studiopass/core/utils/app_contents.dart';
import '../controllers/chat_controller.dart';
import '../utils/chat_timeline.dart';
import '../widgets/call_card.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_input_bar.dart';
import 'package:studiopass/features/home/screens/widgets/home_header.dart';

/// A chat can be opened by tapping a station (the controller prepares everything first) or by tapping a
/// notification (only the route is known). The screen therefore tells the controller which station it
/// shows, and when it is left, instead of assuming someone else already did the work.
class ChatConversationScreen extends StatefulWidget {
  const ChatConversationScreen({super.key});

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  late final ChatController controller;
  late final String stationId;

  /// Call cards follow the call: waiting, on air, ended
  Worker? _callWorker;

  /// "Scroll to the newest message" button, once the reader has scrolled up
  final _showJumpDown = false.obs;

  @override
  void initState() {
    super.initState();
    controller = Get.find<ChatController>();
    stationId = Get.parameters['id'] ?? '';
    controller.scrollController.addListener(_onScroll);
    _watchCalls();
    // After the first frame: the controller changes observable state, which must not happen during build
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.onChatScreenOpened(stationId));
  }

  @override
  void dispose() {
    controller.scrollController.removeListener(_onScroll);
    _callWorker?.dispose();
    // Deferred: observable changes while the widget tree is being torn down are not allowed
    Future.microtask(() => controller.onChatScreenClosed(stationId));
    super.dispose();
  }

  void _onScroll() {
    final sc = controller.scrollController;
    if (!sc.hasClients) return;
    final away = sc.offset > 400;
    if (_showJumpDown.value != away) _showJumpDown.value = away;
  }

  void _watchCalls() {
    if (_callWorker != null || !Get.isRegistered<CallController>()) return;
    _callWorker = ever(Get.find<CallController>().state, (_) => controller.fetchStationCalls());
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            const CallBar(),
            const OfflineBanner(),
            _buildHeader(context),
            Expanded(child: _buildMessageList(context)),
            _buildBalanceChip(context),
            Obx(() => _isOffAir ? _buildOffAirBar(context) : ChatInputBar()),
          ],
        ),
      ),
    );
  }

  // ─── Header: back · station pill (name + live status) · call pill ──────────

  Widget _buildHeader(BuildContext context) {
    final style = ChatStyle.of(context);
    final colors = AppColorScheme.of(context);
    final pillDecoration = BoxDecoration(
      color: style.pill,
      borderRadius: BorderRadius.circular(26.r),
      border: Border.all(color: style.pillBorder),
    );
    final circleDecoration = BoxDecoration(
      color: style.pill,
      shape: BoxShape.circle,
      border: Border.all(color: style.pillBorder),
    );

    // Observed, so the name and logo appear as soon as a notification-opened chat has loaded them
    return Obx(() {
      final conversation = controller.conversations.firstWhereOrNull(
        (c) => c.stationId == stationId,
      );
      final stationName = conversation?.stationName ?? controller.activeStationName.value;
      final rawLogo = conversation?.stationLogo ??
          (controller.activeStationLogo.value.isNotEmpty ? controller.activeStationLogo.value : null);
      final stationLogo = rawLogo != null ? ProfileController.resolveAvatarUrl(rawLogo) : null;
      final isActive = conversation?.isActive ?? controller.activeStationActive.value;
      final show = ShowService.to;

      return Padding(
        padding: EdgeInsets.fromLTRB(10.w, 8.h, 10.w, 6.h),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: 'Back',
              child: InkWell(
                onTap: () => Get.back(),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 44.r,
                  height: 44.r,
                  decoration: circleDecoration,
                  child: Icon(Icons.arrow_back_ios_new_rounded, size: 18.r, color: colors.textPrimary),
                ),
              ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Station profile',
                child: InkWell(
                  onTap: () => _openStationProfile(stationId),
                  borderRadius: BorderRadius.circular(26.r),
                  child: Container(
                    // At least 52, taller when the name or the show line needs two lines
                    constraints: BoxConstraints(minHeight: 52.r),
                    padding: EdgeInsets.only(left: 6.w, right: 10.w, top: 6.h, bottom: 6.h),
                    decoration: pillDecoration,
                    child: Row(
                      children: [
                        AppAvatar(url: stationLogo, radius: 20.r, fallbackIcon: Icons.radio),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: stationName.isEmpty
                                        ? SkeletonShimmer(child: SkeletonBox(width: 120.w, height: 14.h))
                                        : Text(
                                            stationName,
                                            // Large system text: the name may take a second line instead of being cut
                                            maxLines: MediaQuery.textScalerOf(context).scale(10) > 11.5 ? 2 : 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: colors.textPrimary,
                                              fontSize: 16.sp,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  ),
                                  if (isActive) ...[
                                    SizedBox(width: 4.w),
                                    Icon(Icons.verified, color: AppColors.primary, size: 16.r),
                                  ],
                                ],
                              ),
                              SizedBox(height: 2.h),
                              _statusLine(show, colors),
                            ],
                          ),
                        ),
                        // The show check failed: retry from here (the status line says so)
                        if (show.fetchFailed.value && !show.isActive.value && !show.isChannel.value)
                          IconButton(
                            tooltip: 'Check the show again',
                            onPressed: () => show.refresh(),
                            icon: Icon(Icons.refresh_rounded, size: 20.r, color: colors.textSecondary),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (!show.isChannel.value) ...[
              SizedBox(width: 8.w),
              Semantics(
                button: true,
                label: show.isActive.value ? 'Call the studio' : 'Calls open during a live show',
                child: InkWell(
                  onTap: () => _initiateCall(stationId, stationName, rawLogo, isActive),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 52.r,
                    height: 52.r,
                    decoration: circleDecoration,
                    child: Icon(
                      Icons.call_outlined,
                      size: 23.r,
                      color: show.isActive.value
                          ? colors.textPrimary
                          : colors.textSecondary.withValues(alpha: 0.45),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  /// "● LIVE · Afternoon Groove · 1h 12m left", "Off air · …", or the check's own state
  Widget _statusLine(ShowService show, dynamic colors) {
    final base = TextStyle(color: colors.textSecondary, fontSize: 12.5.sp);
    Widget text(String s) => Text(s, maxLines: 2, overflow: TextOverflow.ellipsis, style: base);

    if (show.isChannel.value) return text('Channel · message anytime');
    if (!show.hasLoaded.value) return text('Checking the show…');
    if (show.fetchFailed.value && !show.isActive.value) return text("Couldn't check the show");
    if (!show.isActive.value) return text('Off air · messages open at the next show');

    // The time left is only news near the end of a show; for an all-day show it just made the line longer
    final mins = show.timeRemaining;
    final left = (mins <= 0 || mins > 180) ? '' : ' · ${mins >= 60 ? '${mins ~/ 60}h ' : ''}${mins % 60}m left';
    // One text that may use two lines, so "· 22h 57m left" is never cut off
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: EdgeInsets.only(right: 5.w),
              child: Container(
                width: 7.r,
                height: 7.r,
                decoration: const BoxDecoration(color: ChatStyle.live, shape: BoxShape.circle),
              ),
            ),
          ),
          TextSpan(text: 'LIVE', style: base.copyWith(color: ChatStyle.liveText, fontWeight: FontWeight.w600)),
          TextSpan(text: ' · ${show.showName ?? 'Live show'}$left'),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  /// Header tap: open the station's profile, loading the station first when the home lists do not have it yet.
  bool _openingProfile = false;
  Future<void> _openStationProfile(String stationId) async {
    if (stationId.isEmpty || _openingProfile) return;
    _openingProfile = true;
    final loadTimer = Timer(const Duration(milliseconds: 250), () => CustomProgressDialog.show());
    try {
      final station = await controller.stationForProfile(stationId);
      loadTimer.cancel();
      CustomProgressDialog.hide();
      if (!mounted) return;
      if (station != null) {
        // Replies that arrive while the profile covers the chat are not read yet
        controller.setChatCovered(true);
        await Get.toNamed('/station/$stationId', arguments: station);
        controller.setChatCovered(false);
      } else {
        Get.snackbar('Station', 'Could not open the station profile. Check your connection and try again.');
      }
    } finally {
      loadTimer.cancel();
      _openingProfile = false;
    }
  }

  Future<void> _initiateCall(String stationId, String stationDisplayName, [String? stationLogo, bool isActive = false]) async {
    if (ShowService.to.isChannel.value) return;

    if (!ShowService.to.isActive.value) {
      Get.snackbar(
        'Show Offline',
        'Calls are only available during live shows.',
      );
      return;
    }

    if (controller.remainingMessages.value <= 0) {
      controller.showQuotaModal();
      return;
    }

    final showName = ShowService.to.showName ?? 'Live Show';
    final callController = Get.isRegistered<CallController>()
        ? Get.find<CallController>()
        : Get.put(CallController());
    _watchCalls();

    // Dismissing the dialog cancels the request (the controller cancels the call as soon as it exists)
    CustomProgressDialog.show(onCancel: () => callController.cancelCall());

    final isQueued = await callController.requestCall(
      stationId: stationId,
      stationDisplayName: stationDisplayName,
      activeShowName: showName,
      stationLogoUrl: stationLogo,
      isActive: isActive,
      onRetry: () => _initiateCall(stationId, stationDisplayName, stationLogo, isActive),
    );

    CustomProgressDialog.hide();

    if (isQueued) {
      controller.setChatCovered(true);
      await Get.toNamed(AppRoutes.call);
      controller.setChatCovered(false);
    }
  }

  /// Messaging is closed: a radio/TV station whose show has not started (channels are open any time).
  /// The chat page itself stays open to read; the server also refuses sends outside a live show.
  bool get _isOffAir {
    final show = ShowService.to;
    return !show.isChannel.value && show.hasLoaded.value && !show.fetchFailed.value && !show.isActive.value;
  }

  /// Replaces the composer while the station is off air
  Widget _buildOffAirBar(BuildContext context) {
    final style = ChatStyle.of(context);
    final colors = AppColorScheme.of(context);
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 10.h),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: style.field,
        borderRadius: BorderRadius.circular(26.r),
        border: Border.all(color: style.pillBorder),
      ),
      child: Row(
        children: [
          Icon(Icons.nightlight_round, size: 20.r, color: colors.textSecondary),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'Station is off air. You can message again when the next show starts.',
              style: TextStyle(color: colors.textSecondary, fontSize: 13.5.sp, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  /// Credits left, as a small chip above the composer; tap to open the wallet
  Widget _buildBalanceChip(BuildContext context) {
    final style = ChatStyle.of(context);
    final colors = AppColorScheme.of(context);
    return Obx(() {
      final balance = controller.remainingMessages.value;
      return Padding(
        padding: EdgeInsets.only(top: 2.h, bottom: 2.h),
        child: Semantics(
          button: true,
          label: 'Open wallet. Balance $balance Studio Credits',
          child: InkWell(
            onTap: () => HomeHeader.showWalletSheet(context),
            borderRadius: BorderRadius.circular(14.r),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
              decoration: BoxDecoration(color: style.chip, borderRadius: BorderRadius.circular(14.r)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      text: 'Balance: ',
                      style: TextStyle(color: colors.textSecondary, fontSize: 12.sp),
                      children: [
                        TextSpan(
                          text: '$balance ${balance == 1 ? 'Studio Credit' : 'Studio Credits'}',
                          style: TextStyle(
                            color: balance > 0 ? ChatStyle.brand : AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Icon(balance > 0 ? Icons.chevron_right_rounded : Icons.add_circle_outline_rounded,
                      size: 16.r, color: balance > 0 ? colors.textSecondary : AppColors.error),
                  if (balance <= 0 && AppFeatures.paymentsEnabled) ...[
                    SizedBox(width: 3.w),
                    Text('Top up',
                        style: TextStyle(color: AppColors.error, fontSize: 12.sp, fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  // ─── Timeline ──────────────────────────────────────────────────────────────

  Widget _buildMessageList(BuildContext context) {
    final style = ChatStyle.of(context);
    return Stack(
      children: [
        // Subtle splash-pattern chat wallpaper (low opacity so bubbles stay readable)
        Positioned.fill(
          child: Opacity(
            opacity: 0.06,
            child: Image.asset(
              AppAssets.bgImage,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
        Obx(() {
          final state = controller.threadState.value;
          final list = controller.messages;
          final calls = controller.stationCalls;
          final show = ShowService.to;

          // Nothing to show yet: skeleton while loading, a retry when it failed, a hint when really empty
          if (list.isEmpty && calls.isEmpty) {
            switch (state) {
              case LoadState.initial:
              case LoadState.loading:
              case LoadState.refreshing:
                return AppSkeletons.chatThread();
              case LoadState.error:
                return ErrorState(
                  message: controller.threadError.value ?? "Couldn't load this chat.",
                  onRetry: controller.refreshMessages,
                );
              case LoadState.loaded:
              case LoadState.empty:
                return const EmptyState(
                  icon: Icons.chat_bubble_outline,
                  title: 'No messages yet',
                  subtitle: 'Send a message to the station during a live show.',
                );
            }
          }

          final timeline = buildChatTimeline(
            messages: list,
            calls: calls,
            isChannel: show.isChannel.value,
            now: DateTime.now(),
            liveShowName: show.isActive.value ? show.showName : null,
          );
          final logo = controller.activeStationLogo.value.isNotEmpty
              ? ProfileController.resolveAvatarUrl(controller.activeStationLogo.value)
              : null;
          final showOlderRow = controller.hasOlderMessages.value || controller.isLoadingOlder.value;

          return Column(
            children: [
              RefreshingBar(active: state == LoadState.refreshing),
              if (state == LoadState.error) StaleStrip(onRetry: controller.refreshMessages),
              Expanded(
                // reverse: offset 0 is the newest item, so the list opens at the bottom and new
                // messages need no manual scrolling; older ones load when the top is reached
                child: ListView.builder(
                  controller: controller.scrollController,
                  reverse: true,
                  padding: EdgeInsets.fromLTRB(10.w, 4.h, 10.w, 8.h),
                  itemCount: timeline.length + (showOlderRow ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == timeline.length) {
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        child: const Center(
                          child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                      );
                    }
                    final item = timeline[timeline.length - 1 - index];
                    if (item is TimelineSection) {
                      return _SectionLine(item: item, style: style);
                    }
                    if (item is TimelineCall) {
                      return CallCard(
                        key: ValueKey('call_${item.call.id}'),
                        call: item.call,
                        onTap: item.call.isOngoing
                            ? null
                            : () => _initiateCall(
                                  stationId,
                                  controller.activeStationName.value,
                                  controller.activeStationLogo.value.isEmpty ? null : controller.activeStationLogo.value,
                                  controller.activeStationActive.value,
                                ),
                      );
                    }
                    final m = item as TimelineMessage;
                    return ChatBubble(
                      key: ValueKey(m.message.id),
                      message: m.message,
                      isFirstInGroup: m.isFirstInGroup,
                      stationLogo: logo,
                    );
                  },
                ),
              ),
            ],
          );
        }),
        // Back to the newest message
        Positioned(
          right: 12.w,
          bottom: 10.h,
          child: Obx(() => AnimatedScale(
                scale: _showJumpDown.value ? 1 : 0,
                duration: const Duration(milliseconds: 160),
                child: Semantics(
                  button: true,
                  label: 'Scroll to the newest message',
                  child: Material(
                    color: style.pill,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => controller.scrollToBottom(animated: true),
                      child: SizedBox(
                        width: 42.r,
                        height: 42.r,
                        child: Icon(Icons.keyboard_double_arrow_down_rounded,
                            size: 22.r, color: AppColorScheme.of(context).textPrimary),
                      ),
                    ),
                  ),
                ),
              )),
        ),
      ],
    );
  }
}

/// "──── Today · Afternoon Groove ────": a new day or a new show starts here
class _SectionLine extends StatelessWidget {
  final TimelineSection item;
  final ChatStyle style;
  const _SectionLine({required this.item, required this.style});

  @override
  Widget build(BuildContext context) {
    final line = Expanded(child: Container(height: 1, color: style.line));
    return Padding(
      padding: EdgeInsets.only(top: 14.h, bottom: 6.h),
      child: Row(
        children: [
          line,
          SizedBox(width: 8.w),
          // Centred between the two lines; a very long show name is cut, never pushes the lines away
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.72),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(color: style.chip, borderRadius: BorderRadius.circular(10.r)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (item.isLive) ...[
                    Container(
                      width: 6.r,
                      height: 6.r,
                      decoration: const BoxDecoration(color: ChatStyle.live, shape: BoxShape.circle),
                    ),
                    SizedBox(width: 6.w),
                  ],
                  Flexible(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: style.chipText, fontSize: 11.5.sp, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 8.w),
          line,
        ],
      ),
    );
  }
}
