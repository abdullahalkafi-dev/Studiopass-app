import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/config/app_features.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';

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
    final colors = AppColorScheme.of(context);
    final historyLabel = AppFeatures.paymentsEnabled ? 'Payment history' : 'Credit history';

    return Scaffold(
      body: VaBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () => _chat.fetchCreditBalance(),
            color: AppColors.primary,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
              children: [
                // Header: back, title, history shortcut
                Row(
                  children: [
                    _round(context, Icons.arrow_back_rounded, () => Get.back(), 'Back'),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        'Studio Credits',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 22.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _round(context, Icons.history_rounded, () => Get.toNamed(AppRoutes.paymentHistory), historyLabel),
                  ],
                ),
                SizedBox(height: 16.h),
                _balanceCard(),
                if (AppFeatures.paymentsEnabled) ...[
                  SizedBox(height: 16.h),
                  _buyButton(),
                ],
                SizedBox(height: 24.h),
                Text(
                  'Activity',
                  style: TextStyle(color: colors.textPrimary, fontSize: 19.sp, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 10.h),
                _linkCard(
                  context,
                  icon: Icons.receipt_long_outlined,
                  title: historyLabel,
                  subtitle: AppFeatures.paymentsEnabled ? 'Your credit purchases' : 'Credits added to your wallet',
                  onTap: () => Get.toNamed(AppRoutes.paymentHistory),
                ),
                SizedBox(height: 10.h),
                _linkCard(
                  context,
                  icon: Icons.request_quote_outlined,
                  title: 'Statements',
                  subtitle: 'How your credits were used',
                  onTap: () => Get.toNamed(AppRoutes.statements),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Dark blue card with the client's pink-orange glow and the balance
  Widget _balanceCard() {
    return Container(
      height: 168.h,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26.r),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B1E4F), Color(0xFF1B3A9A)],
        ),
        boxShadow: const [BoxShadow(color: Color(0x330D2A69), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.85, 0.2),
                  radius: 0.95,
                  colors: [Color(0xFFFF316C), Color(0x99FF911D), Color(0x00FF911D)],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 18.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Available balance',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 15.sp, fontWeight: FontWeight.w500),
                ),
                const Spacer(),
                Obx(() => Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${_chat.remainingMessages.value}',
                          style: TextStyle(color: Colors.white, fontSize: 52.sp, fontWeight: FontWeight.w800, height: 1),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          _chat.remainingMessages.value == 1 ? 'credit' : 'credits',
                          style: TextStyle(color: Colors.white, fontSize: 22.sp, fontWeight: FontWeight.w700),
                        ),
                      ],
                    )),
                const Spacer(),
                Text(
                  'Studio Credits',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12.5.sp),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Pink-orange call to action (client style); opens the existing Buy Credits screen
  Widget _buyButton() {
    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.subscriptions),
      child: Container(
        height: 54.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: AppColors.ctaGradient,
          borderRadius: BorderRadius.circular(27.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: Colors.white, size: 22.sp),
            SizedBox(width: 6.w),
            Text(
              'Buy credits',
              style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _round(BuildContext context, IconData icon, VoidCallback onTap, String label) {
    final colors = AppColorScheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42.r,
        height: 42.r,
        decoration: vaGlass(context, circle: true),
        child: Icon(icon, color: colors.textPrimary, size: 22.r, semanticLabel: label),
      ),
    );
  }
}

/// VA1 list row card: round tinted icon, title (and optional subtitle), chevron.
/// Shared by More and Studio Credits.
Widget vaLinkCard(
  BuildContext context, {
  required IconData icon,
  required String title,
  String? subtitle,
  required VoidCallback onTap,
  Color? titleColor,
}) =>
    _linkCard(context, icon: icon, title: title, subtitle: subtitle, onTap: onTap, titleColor: titleColor);

Widget _linkCard(
  BuildContext context, {
  required IconData icon,
  required String title,
  String? subtitle,
  required VoidCallback onTap,
  Color? titleColor,
}) {
  final colors = AppColorScheme.of(context);
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(19.r),
        border: Border.all(color: colors.cardBorder),
        boxShadow: isDark
            ? null
            : const [BoxShadow(color: Color(0x0D0D4769), blurRadius: 18, offset: Offset(0, 5))],
      ),
      child: Row(
        children: [
          Container(
            width: 40.r,
            height: 40.r,
            decoration: BoxDecoration(color: colors.chip, shape: BoxShape.circle),
            child: Icon(icon, color: colors.accentText, size: 21.r),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: titleColor ?? colors.textPrimary,
                    fontSize: 16.5.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: 2.h),
                  Text(subtitle, style: TextStyle(color: colors.textSecondary, fontSize: 13.sp)),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: colors.textSecondary, size: 24.r),
        ],
      ),
    ),
  );
}
