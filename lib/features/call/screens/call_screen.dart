import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import '../controllers/call_controller.dart';
import 'package:studiopass/core/widgets/app_states.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({super.key});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rippleController;
  final CallController controller = Get.find<CallController>();
  Worker? _stateWorker;

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    // Auto-dismiss screen and any open dialogs if call ends remotely
    _stateWorker = ever(controller.state, (state) {
      if (state == CallState.idle && mounted) {
        try {
          Get.until((route) => route.settings.name != AppRoutes.call);
        } catch (_) {
          if (Navigator.canPop(context)) Navigator.pop(context);
        }
      }
    });
  }

  @override
  void dispose() {
    _stateWorker?.dispose();
    _rippleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: const Color(0xFF0C1317), // WhatsApp Dark theme call background
        body: Stack(
          fit: StackFit.expand,
          children: [
            // ─── WhatsApp Dark Mesh Backdrop ──────────────────────────────────
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topCenter,
                  radius: 1.4,
                  colors: [
                    AppColors.primary.withValues(alpha: 0.16),
                    const Color(0xFF101D25),
                    const Color(0xFF0A1014),
                  ],
                ),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  // ─── Top Bar (Minimize & StudioPass Security Badge) ─────────────
                  _buildTopBar(context),

                  const Spacer(flex: 1),

                  // ─── Centerpiece: Station Avatar, Name, Show & Dynamic Status ────
                  _buildCenterpiece(),

                  const Spacer(flex: 2),

                  // ─── Streamlined WhatsApp 3-Button Bottom Dock ──────────────────
                  _buildBottomDock(context),
                  SizedBox(height: 24.h),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Top Bar ─────────────────────────────────────────────────────────────

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Minimize Button (WhatsApp down arrow)
          IconButton(
            icon: Container(
              padding: EdgeInsets.all(6.r),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.1),
              ),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.white,
                size: 26.sp,
              ),
            ),
            onPressed: () => Get.back(),
            tooltip: 'Minimize call',
          ),

          // Security & StudioPass Branding Badge
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.12),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 13.sp,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
                SizedBox(width: 6.w),
                Text(
                  'StudioPass Live Audio',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Balanced Right Spacer
          SizedBox(width: 42.w),
        ],
      ),
    );
  }

  // ─── Centerpiece: Avatar, Station Info, Live Waveform & Timer ───────────

  Widget _buildCenterpiece() {
    return Obx(() {
      final state = controller.state.value;
      final station = controller.stationName.value;
      final show = controller.showName.value;
      final rawLogo = controller.stationLogo.value;
      final logoUrl = rawLogo.isNotEmpty ? ProfileController.resolveAvatarUrl(rawLogo) : '';

      final isActive = state == CallState.active;
      final isConnecting = state == CallState.connecting;
      final isQueued = state == CallState.queued;
      final isRequesting = state == CallState.requesting;
      final isStationActive = controller.isStationActive.value;

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ─── Pulsing Avatar Ripple Rings ──────────────────────────────────
          Stack(
            alignment: Alignment.center,
            children: [
              if (isActive || isConnecting || isQueued)
                AnimatedBuilder(
                  animation: _rippleController,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _RipplePainter(
                        progress: _rippleController.value,
                        color: isQueued ? Colors.amber : AppColors.primary,
                      ),
                      size: Size(210.r, 210.r),
                    );
                  },
                )
              else
                SizedBox(width: 210.r, height: 210.r),

              // Large Station Profile Picture / Logo
              Container(
                width: 124.r,
                height: 124.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF1E2A32),
                  border: Border.all(
                    color: isQueued
                        ? Colors.amber.withValues(alpha: 0.7)
                        : AppColors.primary.withValues(alpha: 0.6),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isQueued ? Colors.amber : AppColors.primary)
                          .withValues(alpha: 0.35),
                      blurRadius: 26,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: logoUrl.isNotEmpty
                      ? AppNetworkImage(url: logoUrl, fit: BoxFit.cover, fallback: _buildAvatarFallback(station))
                      : _buildAvatarFallback(station),
                ),
              ),
            ],
          ),

          SizedBox(height: 18.h),

          // ─── Station Name (Most Important Information) ─────────────────────
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    station.isNotEmpty ? station : 'StudioPass Station',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                if (isStationActive) ...[
                  SizedBox(width: 6.w),
                  Icon(
                    Icons.verified,
                    color: AppColors.primary,
                    size: 22.sp,
                  ),
                ],
              ],
            ),
          ),

          SizedBox(height: 6.h),

          // Active Show Name Badge
          if (show.isNotEmpty) ...[
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Text(
                show,
                style: TextStyle(
                  color: const Color(0xFF64D2FF),
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 16.h),
          ],

          // ─── Dynamic Call Status ──────────────────────────────────────────
          if (isActive) ...[
            // Status: Connected / Reconnecting + Call Timer
            Obx(() {
              final reconnecting = controller.isReconnecting.value;
              return Text(
                reconnecting ? 'Reconnecting…' : 'Connected',
                style: TextStyle(
                  color: reconnecting ? const Color(0xFFFFB800) : const Color(0xFF25D366),
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              );
            }),
            SizedBox(height: 6.h),
            Text(
              controller.durationFormatted,
              style: TextStyle(
                color: Colors.white,
                fontSize: 34.sp,
                fontFamily: 'JetBrains Mono',
                fontWeight: FontWeight.w400,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 14.h),
            _buildAudioWaveform(),
          ] else if (isQueued) ...[
            // ─── WhatsApp Ringing / Waiting for Answer ───────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 14.r,
                  height: 14.r,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white70,
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  'Ringing...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 28.w),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E2A32).withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  'The station is currently speaking with another caller. Please stay on the line while your call is being connected.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5.sp,
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ] else if (isConnecting) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 14.r,
                  height: 14.r,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white70,
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  'Connecting...',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ] else if (isRequesting) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 14.r,
                  height: 14.r,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  'Calling...',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    });
  }

  Widget _buildAvatarFallback(String stationName) {
    final initials = stationName.trim().isNotEmpty
        ? stationName.trim().substring(0, 1).toUpperCase()
        : 'S';
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          color: AppColors.primary,
          fontSize: 42.sp,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ─── Subtle Live Audio Waveform Animation ────────────────────────────────

  Widget _buildAudioWaveform() {
    return AnimatedBuilder(
      animation: _rippleController,
      builder: (context, child) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(9, (index) {
            final t = _rippleController.value * 2 * math.pi;
            final barHeight = 8.h + math.sin(t + index * 0.7).abs() * 16.h;

            return Container(
              margin: EdgeInsets.symmetric(horizontal: 2.5.w),
              width: 3.5.w,
              height: barHeight,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(4.r),
              ),
            );
          }),
        );
      },
    );
  }

  // ─── Streamlined WhatsApp 3-Button Bottom Dock (Mute, Speaker, End Call) ───

  Widget _buildBottomDock(BuildContext context) {
    return Obx(() {
      final isMuted = controller.isMuted.value;
      final isSpeakerOn = controller.isSpeakerOn.value;

      return Container(
        margin: EdgeInsets.symmetric(horizontal: 32.w),
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2A32).withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(36.r),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // 1. Mute Toggle
            _buildDockButton(
              icon: isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
              label: isMuted ? 'Muted' : 'Mute',
              isActive: !isMuted,
              isAlert: isMuted,
              onTap: controller.toggleMute,
            ),

            // 2. Speaker Toggle
            _buildDockButton(
              icon: isSpeakerOn
                  ? Icons.volume_up_rounded
                  : Icons.volume_down_rounded,
              label: isSpeakerOn ? 'Speaker' : 'Earpiece',
              isActive: isSpeakerOn,
              onTap: controller.toggleSpeaker,
            ),

            // 3. End Call Button (Circular Red)
            GestureDetector(
              onTap: () => _confirmEndCall(context),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 54.r,
                    height: 54.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFF4B4B), Color(0xFFD61A1A)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF4B4B).withValues(alpha: 0.45),
                          blurRadius: 16,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.call_end_rounded,
                      size: 26.sp,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    'End',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildDockButton({
    required IconData icon,
    required String label,
    required bool isActive,
    bool isAlert = false,
    required VoidCallback onTap,
  }) {
    Color iconColor = Colors.white;
    Color bgColor = Colors.white.withValues(alpha: 0.1);

    if (isAlert) {
      bgColor = Colors.red.withValues(alpha: 0.2);
      iconColor = const Color(0xFFFF6B6B);
    } else if (isActive) {
      bgColor = AppColors.primary.withValues(alpha: 0.25);
      iconColor = const Color(0xFF64D2FF);
    }

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52.r,
            height: 52.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bgColor,
            ),
            child: Icon(icon, size: 24.sp, color: iconColor),
          ),
          SizedBox(height: 6.h),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 11.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmEndCall(BuildContext context) {
    if (controller.state.value == CallState.queued ||
        controller.state.value == CallState.requesting) {
      controller.cancelCall();
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E2A32),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: const Text(
          'End Call?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Are you sure you want to end this call?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              controller.endCall();
            },
            child: const Text('End Call'),
          ),
        ],
      ),
    );
  }
}

// ─── Radial Concentric Ripple Animation Painter ─────────────────────────────

class _RipplePainter extends CustomPainter {
  final double progress;
  final Color color;

  _RipplePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    for (int i = 0; i < 3; i++) {
      final ringProgress = (progress + (i / 3.0)) % 1.0;
      final radius = 55.0 + ringProgress * (maxRadius - 55.0);
      final opacity = (1.0 - ringProgress).clamp(0.0, 1.0) * 0.35;

      final paint = Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RipplePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
