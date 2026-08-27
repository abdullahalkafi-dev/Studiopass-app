import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/call_controller.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({super.key});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rippleController;
  final CallController controller = Get.find<CallController>();

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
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
            // Dark Gradient Mesh Backdrop
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topCenter,
                  radius: 1.4,
                  colors: [
                    AppColors.primary.withValues(alpha: 0.18),
                    const Color(0xFF101D25),
                    const Color(0xFF0A1014),
                  ],
                ),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  // Top Header with Minimize & Live Encryption Badge
                  _buildTopBar(context),

                  const Spacer(flex: 2),

                  // Center Hero Avatar with Animated Ripple Rings
                  _buildCenterpiece(),

                  const Spacer(flex: 3),

                  // WhatsApp-Style Floating Frosted Glass Bottom Dock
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
                size: 28.sp,
              ),
            ),
            onPressed: () => Get.back(),
            tooltip: 'Minimize call',
          ),

          // Security & Live Status Badge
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

          // In-Call Chat Shortcut
          IconButton(
            icon: Container(
              padding: EdgeInsets.all(6.r),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.1),
              ),
              child: Icon(
                Icons.chat_outlined,
                color: Colors.white,
                size: 20.sp,
              ),
            ),
            onPressed: controller.openInCallChat,
            tooltip: 'Open Chat',
          ),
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
      final op = controller.operatorName.value;
      final isActive = state == CallState.active;
      final isConnecting = state == CallState.connecting;
      final isQueued = state == CallState.queued;
      final isRequesting = state == CallState.requesting;

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Pulsing Avatar Ripple Rings
          Stack(
            alignment: Alignment.center,
            children: [
              if (isActive || isConnecting)
                AnimatedBuilder(
                  animation: _rippleController,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _RipplePainter(
                        progress: _rippleController.value,
                        color: AppColors.primary,
                      ),
                      size: Size(220.r, 220.r),
                    );
                  },
                )
              else
                SizedBox(width: 220.r, height: 220.r),

              // Avatar Circle
              Container(
                width: 120.r,
                height: 120.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primary,
                      const Color(0xFF0077B6),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.4),
                      blurRadius: 24,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    Icons.radio_rounded,
                    size: 56.r,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 20.h),

          // Station Name
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Text(
              station.isNotEmpty ? station : 'StudioPass Station',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 24.sp,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3,
              ),
            ),
          ),

          SizedBox(height: 6.h),

          // Show Name or Operator Name Tag
          if (show.isNotEmpty || op.isNotEmpty) ...[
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
                show.isNotEmpty ? show : op,
                style: TextStyle(
                  color: const Color(0xFF64D2FF),
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 16.h),
          ],

          // Dynamic Status / Live Timer
          if (isActive) ...[
            Text(
              controller.durationFormatted,
              style: TextStyle(
                color: Colors.white,
                fontSize: 32.sp,
                fontFamily: 'JetBrains Mono',
                fontWeight: FontWeight.w400,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 12.h),
            _buildAudioWaveform(),
          ] else if (isQueued) ...[
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 14.r,
                    height: 14.r,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.amber,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Text(
                    'In Waiting Queue — Hold on...',
                    style: TextStyle(
                      color: Colors.amberAccent,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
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
                  'Ringing...',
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
                  'Connecting to Station...',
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

  // ─── Subtle Live Audio Waveform Animation ────────────────────────────────

  Widget _buildAudioWaveform() {
    return AnimatedBuilder(
      animation: _rippleController,
      builder: (context, child) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(9, (index) {
            final t = _rippleController.value * 2 * math.pi;
            final barHeight = 8.h +
                math.sin(t + index * 0.7).abs() * 16.h;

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

  // ─── Floating WhatsApp Bottom Dock ───────────────────────────────────────

  Widget _buildBottomDock(BuildContext context) {
    return Obx(() {
      final isMuted = controller.isMuted.value;
      final isSpeakerOn = controller.isSpeakerOn.value;

      return Container(
        margin: EdgeInsets.symmetric(horizontal: 24.w),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2A32).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(36.r),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // 1. Speaker Toggle
            _buildDockButton(
              icon: isSpeakerOn
                  ? Icons.volume_up_rounded
                  : Icons.volume_down_rounded,
              label: isSpeakerOn ? 'Speaker' : 'Earpiece',
              isActive: isSpeakerOn,
              onTap: controller.toggleSpeaker,
            ),

            // 2. Mic Mute Toggle
            _buildDockButton(
              icon: isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
              label: isMuted ? 'Muted' : 'Mute',
              isActive: !isMuted,
              isAlert: isMuted,
              onTap: controller.toggleMute,
            ),

            // 3. In-Call Chat
            _buildDockButton(
              icon: Icons.chat_bubble_outline_rounded,
              label: 'Chat',
              isActive: false,
              onTap: controller.openInCallChat,
            ),

            // 4. End Call Button (Circular Red)
            GestureDetector(
              onTap: () => _confirmEndCall(context),
              child: Container(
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
            width: 46.r,
            height: 46.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bgColor,
            ),
            child: Icon(icon, size: 22.sp, color: iconColor),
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
      final radius = 60.0 + ringProgress * (maxRadius - 60.0);
      final opacity = (1.0 - ringProgress).clamp(0.0, 1.0) * 0.4;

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
