import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/core/widgets/va_background.dart';

/// VA1 building blocks for the More area (More, Studio Credits, Settings, Calls,
/// Notifications, Statements). Values are the client's CSS px (design width 400).

/// Client inner-page header: round back button (42), left Space Grotesk title (22),
/// optional round glass actions on the right. Transparent, so the page glow shows.
PreferredSizeWidget vaInnerAppBar(
  BuildContext context, {
  required String title,
  List<Widget>? actions,
  VoidCallback? onBack,
}) {
  final colors = AppColorScheme.of(context);
  return AppBar(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    automaticallyImplyLeading: false,
    toolbarHeight: 62.h,
    leadingWidth: 61.w,
    titleSpacing: 10.w,
    leading: Padding(
      padding: EdgeInsets.only(left: 19.w),
      child: Center(
        child: VaRoundButton(
          icon: LucideIcons.arrowLeft,
          label: 'Back',
          glass: false,
          onTap: onBack ?? () => Get.back(),
        ),
      ),
    ),
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 22.sp,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        color: colors.textPrimary,
      ),
    ),
    actions: [
      ...?actions,
      SizedBox(width: 19.w),
    ],
  );
}

/// Client `.round` button: 42 circle. glass = frosted pane (header actions like history, +);
/// otherwise the faint surface circle the client uses behind the back arrow and the QR icon.
class VaRoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String label;
  final bool glass;
  final double size;
  final Color? iconColor;

  const VaRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.label,
    this.glass = true,
    this.size = 42,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final decoration = glass
        ? vaGlass(context, circle: true)
        : BoxDecoration(
            shape: BoxShape.circle,
            color: dark ? const Color(0xFF1B2024) : const Color(0xFFEAF2F8),
          );
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: size.r,
          height: size.r,
          decoration: decoration,
          child: Icon(icon, color: iconColor ?? colors.textPrimary, size: 21.r),
        ),
      ),
    );
  }
}

/// Client row icon: 36 wash circle with the accent line icon.
class VaRowIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;

  const VaRowIcon(this.icon, {super.key, this.size = 36, this.color});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return Container(
      width: size.r,
      height: size.r,
      decoration: vaIconTile(context),
      child: Icon(icon, color: color ?? colors.accentText, size: (size * 0.53).r),
    );
  }
}

/// Client glass row (`section > .row`): radius 18, padding 11/13, white 1 px edge.
/// leading + title/subtitle + trailing. Used by More, Studio Credits, Statements, History.
class VaRowCard extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;
  final int subtitleLines;
  final EdgeInsetsGeometry? padding;

  const VaRowCard({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.titleColor,
    this.subtitleLines = 1,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 60.h),
        padding: padding ?? EdgeInsets.symmetric(horizontal: 13.w, vertical: 11.h),
        decoration: vaGlass(context, radius: 18.r),
        child: Row(
          children: [
            if (leading != null) ...[leading!, SizedBox(width: 12.w)],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: titleColor ?? colors.textPrimary,
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    SizedBox(height: 3.h),
                    Text(
                      subtitle!,
                      maxLines: subtitleLines,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[SizedBox(width: 8.w), trailing!],
          ],
        ),
      ),
    );
  }
}

/// Muted Lucide chevron at the end of a link row.
class VaChevron extends StatelessWidget {
  const VaChevron({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return Icon(LucideIcons.chevronRight, color: colors.textSecondary, size: 20.r);
  }
}

/// Client link row: 36 icon circle, title (and optional subtitle), chevron.
Widget vaLinkCard(
  BuildContext context, {
  required IconData icon,
  required String title,
  String? subtitle,
  required VoidCallback onTap,
  Color? titleColor,
}) =>
    VaRowCard(
      leading: VaRowIcon(icon),
      title: title,
      subtitle: subtitle,
      titleColor: titleColor,
      trailing: const VaChevron(),
      onTap: onTap,
    );

/// Empty / error state in the client style: line icon in a large wash circle, title, hint.
class VaEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  const VaEmptyState({super.key, required this.icon, required this.title, this.message, this.action});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72.r,
            height: 72.r,
            decoration: vaIconTile(context),
            child: Icon(icon, color: colors.accentText, size: 32.r),
          ),
          SizedBox(height: 16.h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppFonts.display,
              color: colors.textPrimary,
              fontSize: 19.sp,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          ),
          if (message != null) ...[
            SizedBox(height: 6.h),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textSecondary, fontSize: 14.sp, height: 1.4),
            ),
          ],
          if (action != null) ...[SizedBox(height: 16.h), action!],
        ],
      ),
    );
  }
}

/// Small text-pill action (client "See all" / "Retry"): wash pill with accent text.
class VaTextPill extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const VaTextPill(this.text, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 9.h),
        decoration: vaIconTile(context),
        child: Text(
          text,
          style: TextStyle(color: colors.accentText, fontSize: 15.sp, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
