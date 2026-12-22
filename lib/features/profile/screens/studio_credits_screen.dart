import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/config/app_features.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import '../widgets/va_rows.dart';

/// VA1 (D7): one place for money. Balance, Buy credits (only when payments are on),
/// payment / credit history and statements. Opened from Home "My Wallet", the chat's
/// balance chip and More > Studio Credits. It only links to the existing screens.
class StudioCreditsScreen extends StatefulWidget {
  const StudioCreditsScreen({super.key});

  @override
  State<StudioCreditsScreen> createState() => _StudioCreditsScreenState();
}

class _StudioCreditsScreenState extends State<StudioCreditsScreen> {
  late final ChatController _chat;

  @override
  void initState() {
    super.initState();
    _chat = Get.isRegistered<ChatController>() ? Get.find<ChatController>() : Get.put(ChatController());
    _chat.fetchCreditBalance();
  }

  @override
  Widget build(BuildContext context) {
    final historyLabel = AppFeatures.paymentsEnabled ? 'Payment history' : 'Credit history';

    return VaScaffold(
      appBar: vaInnerAppBar(
        context,
        title: 'Studio Credits',
        actions: [
          VaRoundButton(
            icon: LucideIcons.history,
            label: historyLabel,
            onTap: () => Get.toNamed(AppRoutes.paymentHistory),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _chat.fetchCreditBalance(),
        color: AppColors.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(19.w, 10.h, 19.w, 32.h),
          children: [
            _balanceCard(),
            if (AppFeatures.paymentsEnabled) ...[
              SizedBox(height: 14.h),
              _buyButton(),
            ],
            SizedBox(height: 22.h),
            const VaSectionTitle('Activity', marker: false),
            SizedBox(height: 12.h),
            vaLinkCard(
              context,
              icon: LucideIcons.wallet,
              title: historyLabel,
              subtitle: AppFeatures.paymentsEnabled ? 'Your credit purchases' : 'Credits added to your wallet',
              onTap: () => Get.toNamed(AppRoutes.paymentHistory),
            ),
            SizedBox(height: 8.h),
            vaLinkCard(
              context,
              icon: LucideIcons.receipt,
              title: 'Statements',
              subtitle: 'How your credits were used',
              onTap: () => Get.toNamed(AppRoutes.statements),
            ),
          ],
        ),
      ),
    );
  }

  /// Client `bal15` balance card: navy -> royal blue -> purple, pink glow on the right,
  /// orange glow in the bottom-right corner and the concentric ring lines.
  Widget _balanceCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: const [BoxShadow(color: Color(0x2617377A), blurRadius: 20, offset: Offset(0, 9))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24.r),
        child: CustomPaint(
          painter: VaBalancePainter(unit: 1.w),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 19.w, vertical: 17.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Available balance',
                  style: TextStyle(color: Colors.white, fontSize: 14.sp, fontWeight: FontWeight.w500),
                ),
                SizedBox(height: 5.h),
                Obx(() => Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${_chat.remainingMessages.value}',
                              style: TextStyle(
                                fontFamily: AppFonts.display,
                                color: Colors.white,
                                fontSize: 46.sp,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -1.4,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Text(
                          _chat.remainingMessages.value == 1 ? 'credit' : 'credits',
                          style: TextStyle(
                            fontFamily: AppFonts.display,
                            color: Colors.white,
                            fontSize: 19.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    )),
                SizedBox(height: 11.h),
                // Glass chip; the app charges 1 Studio Credit for each message sent
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: const Color(0x20FFFFFF),
                    borderRadius: BorderRadius.circular(24.r),
                    border: Border.all(color: const Color(0x40FFFFFF)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.messageCircle, color: Colors.white, size: 15.r),
                      SizedBox(width: 6.w),
                      Text(
                        '1 credit per message',
                        style: TextStyle(color: Colors.white, fontSize: 12.5.sp, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Client main "full" button: dark magenta gradient pill, white 16 w500 text,
  /// soft red shadow and the small orange underline. Opens the existing Buy Credits screen.
  Widget _buyButton() {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => Get.toNamed(AppRoutes.subscriptions),
        child: Container(
          height: 50.h,
          decoration: BoxDecoration(
            gradient: AppColors.ctaGradient,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [BoxShadow(color: Color(0x23EE3753), blurRadius: 16, offset: Offset(0, 6))],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                'Buy credits',
                style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.w500),
              ),
              Positioned(
                bottom: 6.h,
                child: Container(
                  width: 36.w,
                  height: 3.h,
                  decoration: BoxDecoration(
                    gradient: AppColors.fireGradient,
                    borderRadius: BorderRadius.circular(3.r),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints the client's `.bal15` background in CSS order (bottom to top):
/// linear-gradient(115deg, #09193B, #1743AE 70%, #843AE3),
/// radial circle at 87% 50% (#FF3280 10% -> transparent 53%),
/// radial ellipse at 100% 95% (#FF952D 3% -> transparent 38%),
/// then the `:after` ring pattern: repeating ellipses every 8 px with a soft #FFFFFF50 line,
/// on a box from 51% to 103 px past the right edge (40 px above, 30 px below),
/// rotated 32deg and squeezed to 72% width.
class VaBalancePainter extends CustomPainter {
  /// Size of one client CSS px on this screen (1.w)
  final double unit;

  const VaBalancePainter({required this.unit});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // 1) linear-gradient(115deg ...): CSS angle measured clockwise from "up"
    const angle = 115 * math.pi / 180;
    final dir = Offset(math.sin(angle), -math.cos(angle));
    final half = (w * math.sin(angle).abs() + h * math.cos(angle).abs()) / 2;
    final c = rect.center;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          c - dir * half,
          c + dir * half,
          const [Color(0xFF09193B), Color(0xFF1743AE), Color(0xFF843AE3)],
          const [0, 0.7, 1],
        ),
    );

    // 2) pink circle at 87% 50%, farthest-corner radius
    final pinkC = Offset(w * 0.87, h * 0.5);
    final pinkR = math.sqrt(math.pow(w * 0.87, 2) + math.pow(h * 0.5, 2));
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          pinkC,
          pinkR,
          const [Color(0xFFFF3280), Color(0xFFFF3280), Color(0x00FF3280)],
          const [0, 0.10, 0.53],
        ),
    );

    // 3) orange ellipse at 100% 95%, farthest-corner: radii sqrt2 * (w, 0.95h)
    final orangeC = Offset(w, h * 0.95);
    final rx = math.sqrt2 * w;
    final ry = math.sqrt2 * h * 0.95;
    canvas.save();
    canvas.translate(orangeC.dx, orangeC.dy);
    canvas.scale(1, ry / rx);
    canvas.drawRect(
      Rect.fromCircle(center: Offset.zero, radius: rx),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          rx,
          const [Color(0xFFFF952D), Color(0xFFFF952D), Color(0x00FF952D)],
          const [0, 0.03, 0.38],
        ),
    );
    canvas.restore();

    // 4) ring lines (the :after box)
    final left = w * 0.51;
    final right = w + 103 * unit;
    final top = -40 * unit;
    final bottom = h + 30 * unit;
    final boxW = right - left;
    final boxH = bottom - top;
    final center = Offset((left + right) / 2, (top + bottom) / 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(32 * math.pi / 180);
    canvas.scale(0.72, 1);
    canvas.clipRect(Rect.fromCenter(center: Offset.zero, width: boxW, height: boxH));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1 * unit
      ..color = const Color(0x50FFFFFF)
      ..isAntiAlias = true;
    final aspect = boxH / boxW; // ellipse keeps the box proportions
    final maxR = math.sqrt2 * boxW / 2;
    for (double r = 7 * unit; r <= maxR; r += 8 * unit) {
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 2 * aspect), line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant VaBalancePainter oldDelegate) => oldDelegate.unit != unit;
}
