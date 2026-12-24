import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:studiopass/core/utils/app_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:video_player/video_player.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/models/status_model.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';
import '../controllers/status_controller.dart';
import '../widgets/status_reply_bar.dart';
import '../widgets/status_sheets.dart';

class StatusViewerScreen extends StatefulWidget {
  const StatusViewerScreen({super.key});

  @override
  State<StatusViewerScreen> createState() => _StatusViewerScreenState();
}

class _StatusViewerScreenState extends State<StatusViewerScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final StatusController controller = Get.find<StatusController>();

  AnimationController? _animController;
  AnimationController? _heartAnimController;
  Animation<double>? _heartScaleAnim;
  AnimationController? _centerHeartController;
  Animation<double>? _centerHeartScaleAnim;
  Animation<double>? _centerHeartFadeAnim;
  bool _showCenterHeart = false;

  VideoPlayerController? _videoController;

  bool _isPausedByLongPress = false;
  bool _isPausedByUser = false;

  /// The menu or the report form is open
  bool _isPausedBySheet = false;

  /// Held down, paused with the header button, or the listener is busy with a reply or the menu.
  bool get _isPaused =>
      _isPausedByLongPress || _isPausedByUser || _isPausedBySheet || _replyFocus.hasFocus || _sendingReply;
  String? _currentLoadedStatusId;
  bool _closing = false;

  final _replyText = TextEditingController();
  final _replyFocus = FocusNode();
  bool _sendingReply = false;
  String? _replyError;
  StatusReplyInfo? _replyInfo;
  String? _replyInfoStationId;
  bool _keyboardOpen = false;

  /// What was typed, per status: moving on must never send it to another one
  final _replyDrafts = <String, String>{};

  /// One id per text, so tapping send again after a lost answer is not a second paid message
  ({String statusId, String text, String clientId})? _replyAttempt;

  /// Short confirmation over the story (a snackbar would swallow the next close)
  String? _notice;
  Timer? _noticeTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller.onViewerOpened();
    _replyFocus.addListener(_onReplyFocusChanged);
    _replyText.addListener(() {
      final id = _currentLoadedStatusId;
      if (id != null) _replyDrafts[id] = _replyText.text;
    });

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          final current = controller.currentStatus;
          // For non-video, timer completion advances the status
          if (current != null && !current.isVideo) {
            _onStatusFinished();
          }
        }
      });

    // Bottom heart bounce animation
    _heartAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _heartScaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.4).chain(CurveTween(curve: Curves.easeOut)), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.4, end: 1.0).chain(CurveTween(curve: Curves.easeIn)), weight: 50),
    ]).animate(_heartAnimController!);

    // Center bursting heart animation (Instagram story style)
    _centerHeartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          if (mounted) setState(() => _showCenterHeart = false);
        }
      });

    _centerHeartScaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.3)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.3, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 40,
      ),
    ]).animate(_centerHeartController!);

    _centerHeartFadeAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
    ]).animate(_centerHeartController!);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startCurrentStatus();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _animController?.stop();
      _videoController?.pause();
    } else if (state == AppLifecycleState.resumed && !_isPaused) {
      _animController?.forward();
      _videoController?.play();
    }
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final open = View.of(context).viewInsets.bottom > 0;
    // The back key hides the keyboard but keeps the focus, which would leave the story paused
    if (_keyboardOpen && !open) _replyFocus.unfocus();
    _keyboardOpen = open;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // After this frame: other screens listen to the feed and cannot rebuild while this one is removed
    Future.microtask(controller.onViewerClosed);
    _noticeTimer?.cancel();
    _replyFocus.removeListener(_onReplyFocusChanged);
    _replyFocus.dispose();
    _replyText.dispose();
    _animController?.dispose();
    _heartAnimController?.dispose();
    _centerHeartController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  void _syncPlayback() {
    if (_isPaused) {
      _animController?.stop();
      _videoController?.pause();
    } else {
      _animController?.forward();
      _videoController?.play();
    }
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  void _showNotice(String text) {
    if (!mounted) return;
    _noticeTimer?.cancel();
    setState(() => _notice = text);
    _noticeTimer = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  // ─── Menu: report, mute ───────────────────────────────────────────────────

  Future<void> _openMenu(StationWithStatuses station, StatusModel status) async {
    _replyFocus.unfocus();
    _isPausedBySheet = true;
    _syncPlayback();
    final wasMuted = controller.isStationMuted(station.station.id);
    final action = await showStatusMenu(context, stationName: station.station.name, muted: wasMuted);
    if (!mounted) return;

    if (action == StatusMenuAction.report) {
      final sent = await showStatusReportSheet(
        context,
        onSend: (reason, note) => controller.reportStatus(status.id, reason, note),
      );
      if (!mounted) return;
      if (sent) _showNotice('Thank you. Your report was sent.');
    }
    _isPausedBySheet = false;
    _syncPlayback();

    if (action == StatusMenuAction.toggleMute) {
      final error = await controller.setStationMuted(station.station, !wasMuted);
      final name = station.station.name;
      _showNotice(error ?? (wasMuted ? 'Updates from $name are on again.' : 'Updates from $name are muted. You can still chat.'));
    }
  }

  // ─── Reply ────────────────────────────────────────────────────────────────

  void _onReplyFocusChanged() {
    if (!mounted) return;
    setState(() {});
    _syncPlayback();
    if (_replyFocus.hasFocus) _refreshReplyInfo();
  }

  Future<void> _refreshReplyInfo({bool force = false}) async {
    final stationId = controller.currentStation?.station.id;
    if (stationId == null || !(controller.currentStatus?.acceptsReplies ?? false)) return;
    if (_replyInfoStationId != stationId) {
      _replyInfoStationId = stationId;
      _replyInfo = null;
    }
    final info = await controller.loadReplyInfo(stationId, force: force);
    if (!mounted || _replyInfoStationId != stationId) return;
    setState(() => _replyInfo = info);
  }

  /// Automatic posts and channels without a chat take no replies.
  bool _showsReplyBar(StatusModel status) {
    final info = _replyInfo;
    return status.acceptsReplies && (info == null || info.canReply || info.isOffAir);
  }

  Future<void> _sendReply(StationWithStatuses station, StatusModel status) async {
    final text = _replyText.text.trim();
    if (text.isEmpty || _sendingReply) return;
    final stationId = station.station.id;
    setState(() {
      _sendingReply = true;
      _replyError = null;
    });

    // Checked again before anything is charged: the show may have ended while the listener was typing
    final info = await controller.loadReplyInfo(stationId);
    if (info != null && !info.canReply) {
      _finishReply(info: info);
      return;
    }

    var attempt = _replyAttempt;
    if (attempt == null || attempt.statusId != status.id || attempt.text != text) {
      attempt = (statusId: status.id, text: text, clientId: ChatController.newClientMessageId());
      _replyAttempt = attempt;
    }
    final chat = Get.find<ChatController>();
    final outcome = await chat.sendStatusReply(
      stationId: stationId,
      statusId: status.id,
      text: text,
      clientMessageId: attempt.clientId,
    );
    if (!mounted) {
      if (outcome == StatusReplyOutcome.unconfirmed) {
        Get.snackbar('Reply not confirmed', 'The network did not answer. Check your chat with ${station.station.name} before sending again.');
      } else if (outcome != StatusReplyOutcome.sent) {
        Get.snackbar('Not sent', 'Your reply to ${station.station.name} was not sent.');
      }
      return;
    }

    switch (outcome) {
      case StatusReplyOutcome.sent:
        _replyAttempt = null;
        _replyText.clear();
        _finishReply();
        _showNotice('Reply sent to ${station.station.name}');
      case StatusReplyOutcome.noCredits:
        // The story waits until the listener comes back from the top-up page and presses play
        _isPausedByUser = true;
        _finishReply(error: 'You have no Studio Credits left. Nothing was sent.');
        chat.showQuotaModal();
      case StatusReplyOutcome.offAir:
        final now = await controller.loadReplyInfo(stationId, force: true);
        _finishReply(info: now, error: 'No show is on air right now. Nothing was charged.');
      case StatusReplyOutcome.unavailable:
        _finishReply(error: 'This status takes no more replies. Nothing was charged.');
      case StatusReplyOutcome.unconfirmed:
        _finishReply(keepTyping: true, error: 'No answer from the network. Tap send again, you will not be charged twice.');
      case StatusReplyOutcome.failed:
        _finishReply(keepTyping: true, error: 'Your reply could not be sent. Please try again.');
    }
  }

  void _finishReply({StatusReplyInfo? info, String? error, bool keepTyping = false}) {
    if (!mounted) return;
    setState(() {
      _sendingReply = false;
      _replyError = error;
      if (info != null) _replyInfo = info;
    });
    if (!keepTyping) _replyFocus.unfocus();
    _syncPlayback();
  }

  void _triggerHeartEffectAndLike(String statusId) {
    // Burst center heart animation every time
    setState(() => _showCenterHeart = true);
    _centerHeartController?.forward(from: 0.0);

    // Bounce bottom heart icon
    _heartAnimController?.forward(from: 0.0);

    // One-way like in controller (no duplicate API call if already liked)
    controller.likeStatus(statusId);
  }

  void _navigateToStationDetail(StationWithStatuses station) {
    _videoController?.pause();
    _animController?.stop();

    StationModel? targetStation;
    if (Get.isRegistered<HomeController>()) {
      final hc = Get.find<HomeController>();
      for (final l in [hc.radioList, hc.tvList, hc.channelsList]) {
        final s = l.firstWhereOrNull((item) => item.id == station.station.id);
        if (s != null) {
          targetStation = s;
          break;
        }
      }
    }

    targetStation ??= StationModel(
      id: station.station.id,
      name: station.station.name,
      stationCode: '',
      category: 'radio',
      logo: station.station.logo,
      isLive: false,
      isVerified: station.station.isActive,
      followersCount: 0,
      isFollowing: false,
    );

    Get.toNamed(
      AppRoutes.stationDetail,
      arguments: targetStation,
    )?.then((_) {
      if (mounted) _syncPlayback();
    });
  }

  void _onStatusFinished() {
    final hasNext = controller.nextStatus();
    if (hasNext) {
      _startCurrentStatus();
    } else {
      _close();
    }
  }

  void _startCurrentStatus() {
    final status = controller.currentStatus;
    if (status == null) return;

    _currentLoadedStatusId = status.id;
    // Each new update starts playing, like the client viewer.
    _isPausedByUser = false;
    _replyError = null;
    final draft = _replyDrafts[status.id] ?? '';
    if (_replyText.text != draft) _replyText.text = draft;
    _refreshReplyInfo();
    _animController?.stop();
    _animController?.reset();

    // Dispose previous video controller
    _videoController?.pause();
    _videoController?.dispose();
    _videoController = null;

    if (status.isVideo && status.hasMedia) {
      final videoUrl = _resolveMinioUrl(status.media!);
      final vController = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
      _videoController = vController;

      vController.initialize().then((_) {
        if (!mounted || _currentLoadedStatusId != status.id) return;
        final videoDuration = vController.value.duration;
        final effectiveDuration = videoDuration.inSeconds > 30
            ? const Duration(seconds: 30)
            : (videoDuration.inMilliseconds < 1000
                ? const Duration(seconds: 5)
                : videoDuration);

        _animController?.duration = effectiveDuration;
        vController.setVolume(controller.isMuted.value ? 0.0 : 1.0);
        if (!_isPaused) vController.play();

        // Listen for playback completion and buffering
        vController.addListener(() {
          if (!mounted || _videoController == null || _currentLoadedStatusId != status.id) return;
          final val = vController.value;

          // Buffer sync
          if (val.isBuffering && _animController != null && _animController!.isAnimating) {
            _animController!.stop();
          } else if (!val.isBuffering && _animController != null && !_animController!.isAnimating && !_isPaused) {
            _animController!.forward();
          }

          // Advance when video naturally ends (with 250ms completion window for hardware decoder padding)
          final isEnded = val.isInitialized &&
              val.duration > Duration.zero &&
              (val.position >= (val.duration - const Duration(milliseconds: 250)) ||
                  (!val.isPlaying && val.position > Duration.zero && val.position >= (val.duration - const Duration(milliseconds: 500))));

          if (isEnded && !_isPaused) {
            _onStatusFinished();
          }

          setState(() {});
        });

        _animController?.reset();
        if (!_isPaused) _animController?.forward();
        setState(() {});
      }).catchError((err) {
        debugPrint("Video player initialize error: $err");
        if (!mounted) return;
        _animController?.duration = const Duration(seconds: 5);
        _animController?.reset();
        if (!_isPaused) _animController?.forward();
        setState(() {});
      });
    } else {
      _animController?.duration = const Duration(seconds: 5);
      _animController?.forward(from: 0.0);
      setState(() {});
    }
  }

  void _toggleMute() {
    controller.toggleMute();
    _videoController?.setVolume(controller.isMuted.value ? 0.0 : 1.0);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      // The keyboard covers the story; only the reply box moves up
      resizeToAvoidBottomInset: false,
      body: Obx(() {
        final station = controller.currentStation;
        final status = controller.currentStatus;

        if (station == null || status == null) {
          return Center(
            child: Text(
              'No status to display',
              style: TextStyle(color: Colors.white, fontSize: 16.sp),
            ),
          );
        }

        // If status changed via external trigger, reload
        if (_currentLoadedStatusId != status.id) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _startCurrentStatus();
          });
        }

        return _buildViewer(context, colors, station, status);
      }),
    );
  }

  Widget _buildViewer(
    BuildContext context,
    AppColorScheme colors,
    StationWithStatuses station,
    StatusModel status,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Stack(
      children: [
        // Interactive Gesture Container for Tap, Double Tap and Hold
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            if (_sendingReply) return;
            if (_replyFocus.hasFocus) {
              _replyFocus.unfocus();
              return;
            }
            final tapX = details.localPosition.dx;
            if (tapX < screenWidth * 0.35) {
              // Tap Left -> Previous
              controller.previousStatus();
              _startCurrentStatus();
            } else if (tapX > screenWidth * 0.65) {
              // Tap Right -> Next
              final hasNext = controller.nextStatus();
              if (hasNext) {
                _startCurrentStatus();
              } else {
                _close();
              }
            }
          },
          onDoubleTap: () => _triggerHeartEffectAndLike(status.id),
          onLongPressStart: (_) {
            _isPausedByLongPress = true;
            _animController?.stop();
            _videoController?.pause();
          },
          onLongPressEnd: (_) {
            _isPausedByLongPress = false;
            _syncPlayback();
          },
          onVerticalDragEnd: (details) {
            // Swipe down (or back) to close — WhatsApp-style
            final dy = details.primaryVelocity ?? 0;
            if (dy <= 400) return;
            if (_replyFocus.hasFocus) {
              _replyFocus.unfocus();
            } else {
              _close();
            }
          },
          child: SizedBox.expand(
            child: _buildMediaContent(status, colors),
          ),
        ),

        // Center bursting heart animation (Instagram story style)
        if (_showCenterHeart)
          Center(
            child: IgnorePointer(
              child: FadeTransition(
                opacity: _centerHeartFadeAnim ?? const AlwaysStoppedAnimation(1.0),
                child: ScaleTransition(
                  scale: _centerHeartScaleAnim ?? const AlwaysStoppedAnimation(1.0),
                  child: Icon(
                    Icons.favorite,
                    size: 110.w,
                    color: Colors.redAccent.withValues(alpha: 0.95),
                    shadows: const [
                      Shadow(
                        blurRadius: 24,
                        color: Colors.black54,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

        // Gradient overlay (top)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Container(
              height: 120.h,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.7),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),

        // Gradient overlay (bottom)
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Container(
              height: _showsReplyBar(status) ? 200.h : 140.h,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.8),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),

        // Progress bars at top
        Positioned(
          top: MediaQuery.of(context).padding.top + 8.h,
          left: 10.w,
          right: 10.w,
          child: _buildProgressBars(status),
        ),

        // Header (Station Info + Back Button)
        Positioned(
          top: MediaQuery.of(context).padding.top + 18.h,
          left: 12.w,
          right: 12.w,
          child: _buildHeader(station, status),
        ),

        // The story steps back while a reply is being typed. Always in the tree: adding it on focus would shift
        // the reply box to a new place in the list, rebuild it and close the keyboard that just opened.
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 160),
              opacity: _replyFocus.hasFocus ? 1 : 0,
              child: ColoredBox(color: Colors.black.withValues(alpha: 0.35)),
            ),
          ),
        ),

        _buildBottom(station, status),
      ],
    );
  }

  /// Views, then "Reply to status" with the like button beside it (client viewer). Without replies: views and like.
  Widget _buildBottom(StationWithStatuses station, StatusModel status) {
    final media = MediaQuery.of(context);
    final keyboard = _replyFocus.hasFocus ? media.viewInsets.bottom : 0.0;
    final showsReply = _showsReplyBar(status);
    return Positioned(
      key: const ValueKey('status-bottom'),
      left: 14.w,
      right: 14.w,
      bottom: keyboard + media.padding.bottom + 12.h,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_notice != null)
            Align(
              child: Semantics(
                liveRegion: true,
                child: Container(
                  margin: EdgeInsets.only(bottom: 14.h),
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                  decoration: BoxDecoration(color: const Color(0xF0171C20), borderRadius: BorderRadius.circular(14.r)),
                  child: Text(
                    _notice!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 13.5.sp, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ),
          if (showsReply) ...[
            if (!_replyFocus.hasFocus) ...[
              _buildViewCount(status),
              SizedBox(height: 10.h),
            ],
            Row(
              key: const ValueKey('status-reply-row'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: StatusReplyBar(
                    controller: _replyText,
                    focusNode: _replyFocus,
                    info: _replyInfo,
                    sending: _sendingReply,
                    error: _replyError,
                    onSend: () => _sendReply(station, status),
                  ),
                ),
                SizedBox(width: 10.w),
                _buildLikeButton(status),
              ],
            ),
          ] else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_buildViewCount(status), _buildLikeButton(status)],
            ),
        ],
      ),
    );
  }

  Widget _buildMediaContent(StatusModel status, AppColorScheme colors) {
    // Built-in StudioPass sticker status
    if (status.mediaType == 'sticker' || (status.stickerUrl != null && status.stickerUrl!.isNotEmpty)) {
      final path = status.stickerUrl ?? '';
      String assetPath = path;
      if (path.startsWith('/stickers/')) {
        assetPath = 'assets/stickers/${path.split('/').last}';
      }
      return Container(
        color: const Color(0xFF1a1030),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 200.w,
              height: 200.w,
              child: SvgPicture.asset(
                assetPath,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.sticky_note_2,
                  size: 80.w,
                  color: Colors.white54,
                ),
              ),
            ),
            if (status.content.isNotEmpty) ...[
              SizedBox(height: 16.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Text(
                  status.content,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (!status.hasMedia) {
      return _buildTextFallback(status, colors);
    }

    if (status.isVideo) {
      Widget videoWidget;
      if (_videoController != null && _videoController!.value.isInitialized) {
        final videoSize = _videoController!.value.size;
        // Fill the screen only when the video already has (almost) the screen shape;
        // landscape, square and 3:4 videos are shown whole instead of being cropped.
        final screenSize = MediaQuery.of(context).size;
        final videoAspect = videoSize.height > 0 ? videoSize.width / videoSize.height : 0.5625;
        final screenAspect = screenSize.height > 0 ? screenSize.width / screenSize.height : 0.5;
        final fillScreen = (videoAspect - screenAspect).abs() <= 0.15;
        videoWidget = Stack(
          fit: StackFit.expand,
          children: [
            if (!fillScreen) ...[
              if (status.thumbnail != null && status.thumbnail!.isNotEmpty)
                Image.network(
                  _resolveMinioUrl(status.thumbnail!),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(color: Colors.black),
                )
              else
                Container(color: Colors.black),
              Container(color: Colors.black.withValues(alpha: 0.65)),
            ],
            SizedBox.expand(
              child: FittedBox(
                fit: fillScreen ? BoxFit.cover : BoxFit.contain,
                child: SizedBox(
                  width: videoSize.width > 0 ? videoSize.width : 720,
                  height: videoSize.height > 0 ? videoSize.height : 1280,
                  child: VideoPlayer(_videoController!),
                ),
              ),
            ),
          ],
        );
      } else {
        // Show video thumbnail while video loads
        videoWidget = Stack(
          fit: StackFit.expand,
          children: [
            if (status.thumbnail != null && status.thumbnail!.isNotEmpty) ...[
              Image.network(
                _resolveMinioUrl(status.thumbnail!),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(color: Colors.black),
              ),
              Container(color: Colors.black.withValues(alpha: 0.65)),
              Center(
                child: Image.network(
                  _resolveMinioUrl(status.thumbnail!),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                ),
              ),
            ] else
              Container(color: Colors.black),
            const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ],
        );
      }

      return Stack(
        fit: StackFit.expand,
        children: [
          videoWidget,
          // Bottom caption overlay for videos if caption text exists
          if (status.content.isNotEmpty)
            Positioned(
              left: 20.w,
              right: 20.w,
              bottom: MediaQuery.of(context).padding.bottom + (_showsReplyBar(status) ? 138.h : 75.h),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  status.content,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.3,
                    shadows: const [
                      Shadow(blurRadius: 8, color: Colors.black, offset: Offset(0, 1)),
                      Shadow(blurRadius: 16, color: Colors.black87),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
        ],
      );
    }

    // Image Status (Adaptive full contain with ambient backdrop)
    return Stack(
      fit: StackFit.expand,
      children: [
        // Ambient blurred backdrop
        Image.network(
          _resolveMinioUrl(status.media!),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(color: Colors.black),
        ),
        // Darkened ambient blur overlay
        Container(
          color: Colors.black.withValues(alpha: 0.65),
        ),
        // Sharp full-view media centered with contain
        Center(
          child: Image.network(
            _resolveMinioUrl(status.media!),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Container(color: Colors.black),
          ),
        ),
        // Dark overlay for text readability
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.25),
                Colors.black.withValues(alpha: 0.45),
                Colors.black.withValues(alpha: 0.25),
              ],
            ),
          ),
        ),
        // Text overlay caption
        if (status.content.isNotEmpty)
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.w),
              child: Text(
                status.content,
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  height: 1.4,
                  shadows: const [
                    Shadow(blurRadius: 12, color: Colors.black, offset: Offset(0, 2)),
                    Shadow(blurRadius: 24, color: Colors.black87),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildProgressBars(StatusModel status) {
    final totalStatuses = controller.totalStatusesForCurrentStation;
    final currentIndex = controller.selectedStatusIndex.value;

    return AnimatedBuilder(
      animation: _animController ?? const AlwaysStoppedAnimation(0.0),
      builder: (context, _) {
        double currentActiveProgress = _animController?.value ?? 0.0;

        // If video, calculate progress directly from video playback position
        if (status.isVideo && _videoController != null && _videoController!.value.isInitialized) {
          final posMs = _videoController!.value.position.inMilliseconds;
          final durMs = _videoController!.value.duration.inMilliseconds;
          if (durMs > 0) {
            currentActiveProgress = (posMs / durMs).clamp(0.0, 1.0);
          }
        }

        return Row(
          children: List.generate(totalStatuses, (index) {
            double barProgress = 0.0;
            if (index < currentIndex) {
              barProgress = 1.0;
            } else if (index == currentIndex) {
              barProgress = currentActiveProgress;
            }

            return Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 2.w),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2.r),
                  child: Container(
                    height: 3.h,
                    color: Colors.white.withValues(alpha: 0.3),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: barProgress.clamp(0.0, 1.0),
                        child: Container(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildHeader(StationWithStatuses station, StatusModel status) {
    return Row(
      children: [
        GestureDetector(
          onTap: _close,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: EdgeInsets.all(4.w),
            child: Icon(
              LucideIcons.x,
              color: Colors.white,
              size: 26.w,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        // Station avatar & name (tappable -> navigates to StationDetailScreen)
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _navigateToStationDetail(station),
            child: Row(
              children: [
                // Station avatar
                Container(
                  width: 38.w,
                  height: 38.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 2.w),
                  ),
                  child: ClipOval(
                    child: station.station.logo != null && station.station.logo!.isNotEmpty
                        ? Image.network(
                            _resolveMinioUrl(station.station.logo!),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => _buildDefaultAvatar(),
                          )
                        : _buildDefaultAvatar(),
                  ),
                ),
                SizedBox(width: 10.w),
                // Station name + time
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              station.station.name,
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (station.station.isActive) ...[
                            SizedBox(width: 4.w),
                            Icon(Icons.verified, size: 16.w, color: AppColors.primary),
                          ],
                        ],
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        formatDayTime(status.createdAt),
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 8.w),
        _roundHeaderButton(
          icon: LucideIcons.ellipsisVertical,
          label: 'More',
          onTap: () => _openMenu(station, status),
        ),
        if (status.isVideo && _videoController != null) ...[
          SizedBox(width: 8.w),
          _roundHeaderButton(
            icon: controller.isMuted.value ? LucideIcons.volumeX : LucideIcons.volume2,
            label: controller.isMuted.value ? 'Unmute' : 'Mute',
            onTap: _toggleMute,
          ),
        ],
        SizedBox(width: 8.w),
        _roundHeaderButton(
          icon: _isPausedByUser ? LucideIcons.play : LucideIcons.pause,
          label: _isPausedByUser ? 'Play' : 'Pause',
          onTap: _togglePause,
        ),
      ],
    );
  }

  void _togglePause() {
    setState(() => _isPausedByUser = !_isPausedByUser);
    _syncPlayback();
  }

  /// Client `.dark .round`: frosted white circle.
  Widget _roundHeaderButton({required IconData icon, required String label, required VoidCallback onTap}) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              width: 40.w,
              height: 40.w,
              alignment: Alignment.center,
              color: Colors.white.withValues(alpha: 0.14),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: Icon(icon, key: ValueKey(icon), color: Colors.white, size: 19.w),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildViewCount(StatusModel status) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: Colors.black38,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white12, width: 1.w),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.remove_red_eye_outlined, size: 16.w, color: Colors.white70),
          SizedBox(width: 6.w),
          Text(
            '${status.viewCount}',
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLikeButton(StatusModel status) {
    final isLiked = status.isLiked;

    return GestureDetector(
      onTap: () => _triggerHeartEffectAndLike(status.id),
      child: Container(
        width: 46.r,
        height: 46.r,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isLiked ? Colors.redAccent.withValues(alpha: 0.25) : Colors.black45,
          shape: BoxShape.circle,
          border: Border.all(
            color: isLiked ? Colors.redAccent.withValues(alpha: 0.6) : Colors.white24,
            width: 1.w,
          ),
        ),
        child: ScaleTransition(
          scale: _heartScaleAnim ?? const AlwaysStoppedAnimation(1.0),
          child: Icon(
            isLiked ? Icons.favorite : Icons.favorite_border,
            size: 20.w,
            color: isLiked ? Colors.redAccent : Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildTextFallback(StatusModel status, AppColorScheme colors) {
    return Container(
      color: Colors.black,
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (status.topFan != null) ...[
            Icon(Icons.emoji_events, size: 48.w, color: AppColors.warning),
            SizedBox(height: 16.h),
            Text(
              status.topFan!.name,
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              '#${status.topFan!.rank} Top Fan',
              style: TextStyle(
                fontSize: 16.sp,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else ...[
            Text(
              status.content,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDefaultAvatar() {
    return Container(
      color: Colors.grey[800],
      child: Icon(
        Icons.radio_button_checked,
        size: 24.w,
        color: Colors.white54,
      ),
    );
  }

  String _resolveMinioUrl(String path) {
    return ApiEndpoints.minioImageUrl(path);
  }
}
