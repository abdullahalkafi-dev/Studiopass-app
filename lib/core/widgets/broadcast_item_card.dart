import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_colors.dart';
import 'va_background.dart';
import 'package:get/get.dart';
import '../utils/station_status_link.dart';
import '../models/station_model.dart';
import '../../features/profile/controllers/profile_controller.dart';

class BroadcastItemCard extends StatelessWidget {
  final StationModel station;
  final VoidCallback? onTap;
  final VoidCallback? onFollowTap;
  final VoidCallback? onMessageTap;
  final VoidCallback? onDetailsTap;
  final String? actionText;
  final bool showTypeBadge;

  const BroadcastItemCard({
    super.key,
    required this.station,
    this.onTap,
    this.onFollowTap,
    this.onMessageTap,
    this.onDetailsTap,
    this.actionText,
    this.showTypeBadge = false,
  });

  bool get _isTv => station.category.toLowerCase() == 'tv';

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final handleMainTap = onMessageTap ?? onTap;
    final handleDetailsTap = onDetailsTap ?? onTap;
    final actionLabel = _getActionLabel();
    final isTv = _isTv;

    // VA1 (D5): tap row = open chat (or vote / challenges for channels); tap name = details;
    // tap logo = the station's status when it has one, otherwise details.
    // Client station17 row: glass card radius 22, padding 12/10, min height 85 (TV rows: tv17,
    // blue-to-pink tint and min height 100, rounded-square logo).
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: handleMainTap,
      child: Container(
        constraints: BoxConstraints(minHeight: (isTv ? 100 : 85).h),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 12.h),
        decoration: isTv && !isDark ? _tvDecoration() : vaGlass(context, radius: 22.r),
        child: Row(
          children: [
            _StationLogo(
              station: station,
              square: isTv,
              onFallbackTap: handleDetailsTap,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: 28.h),
                    child: Row(
                      children: [
                        Flexible(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: handleDetailsTap,
                            child: Text(
                              station.name,
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.4,
                                height: 1.25,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (station.isActive) ...[
                          SizedBox(width: 4.w),
                          Icon(Icons.verified, color: _verifiedBlue, size: 15.sp),
                        ],
                        if (station.hasActiveChallenge) ...[
                          SizedBox(width: 5.w),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                            decoration: BoxDecoration(
                              gradient: AppColors.fireGradient,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(LucideIcons.trophy, size: 9.sp, color: Colors.white),
                                SizedBox(width: 2.w),
                                Text(
                                  'LIVE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 8.sp,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      if (showTypeBadge) ...[
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF20353F) : const Color(0xFFDEF3FF),
                            borderRadius: BorderRadius.circular(5.r),
                          ),
                          child: Text(
                            station.category.toUpperCase(),
                            style: TextStyle(
                              color: isDark ? const Color(0xFF6ED8FF) : colors.accentText,
                              fontSize: 8.5.sp,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                      ],
                      Expanded(child: _subtitle(colors, isDark)),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: 5.w),
            // Follow (heart) with the compact follower count under it (D4)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onFollowTap,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: 39.w, maxWidth: 39.w, minHeight: 40.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: station.isFollowing
                          ? Icon(
                              Icons.favorite,
                              key: const ValueKey<bool>(true),
                              color: _likedPink,
                              size: 22.sp,
                            )
                          : Icon(
                              LucideIcons.heart,
                              key: const ValueKey<bool>(false),
                              color: colors.textSecondary,
                              size: 21.sp,
                            ),
                    ),
                    if (station.followersCount > 0) ...[
                      SizedBox(height: 1.h),
                      Text(
                        formatCompactCount(station.followersCount),
                        maxLines: 1,
                        style: TextStyle(
                          color: isDark ? const Color(0xFFC6D0D6) : colors.textSecondary,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w500,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SizedBox(width: 5.w),
            // Action tile: same action as tapping the row (chat, or vote / challenges)
            GestureDetector(
              onTap: handleMainTap,
              child: Container(
                width: 39.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF20353F) : const Color(0xFFDEF3FF),
                  borderRadius: BorderRadius.circular(15.r),
                ),
                child: Icon(
                  _getActionIcon(actionLabel),
                  color: isDark ? const Color(0xFF6ED8FF) : colors.textPrimary,
                  size: 20.sp,
                  semanticLabel: actionLabel,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _verifiedBlue = Color(0xFF009FEB);
  static const _likedPink = Color(0xFFFF3973);

  /// Client tv17: 115deg gradient of #157DFF at 8% and #FA5579 at 14% opacity over white,
  /// with the same white edge and soft shadow as the glass rows (light mode only).
  BoxDecoration _tvDecoration() {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment(-0.91, -0.42),
        end: Alignment(0.91, 0.42),
        colors: [Color(0xFFECF4FF), Color(0xFFFEE8ED)],
      ),
      borderRadius: BorderRadius.circular(22.r),
      border: Border.all(color: const Color(0x85FFFFFF)),
      boxShadow: const [BoxShadow(color: Color(0x0E12375A), blurRadius: 16, offset: Offset(0, 5))],
    );
  }

  /// Live: small blue level bars and the show name (client now17, 12 px muted). Off air: "Off air".
  /// Channels show their type instead.
  Widget _subtitle(AppColorScheme colors, bool isDark) {
    final style = TextStyle(
      color: isDark ? const Color(0xFFC6D0D6) : colors.textSecondary,
      fontSize: 12.sp,
      fontWeight: FontWeight.w400,
      height: 1.5,
    );
    if (station.category == 'channel' || station.category == 'channels') {
      final text = station.channelType == 'polls'
          ? 'Polls'
          : station.channelType == 'challenges'
              ? 'Challenges'
              : 'Channel';
      return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    }
    final live = station.isLive;
    final name = station.currentShowName;
    return Row(
      children: [
        if (live) ...[
          const _LevelBars(),
          SizedBox(width: 5.w),
        ],
        Flexible(
          child: Text(
            live ? (name != null && name.isNotEmpty ? name : 'Live now') : 'Off air',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    );
  }

  String _getActionLabel() {
    if (actionText != null && actionText!.isNotEmpty) {
      return actionText!;
    }
    if (station.category == 'channel') {
      if (station.channelType == 'polls') return 'Vote';
      if (station.channelType == 'challenges') return 'Challenges';
    }
    return 'Message';
  }

  IconData _getActionIcon(String label) {
    if (label == 'Vote') {
      return LucideIcons.vote;
    } else if (label == 'Challenges') {
      return LucideIcons.trophy;
    }
    return LucideIcons.messageCircle;
  }
}

/// D4: compact follower count, e.g. 950, 1.3K, 12K, 2.4M
String formatCompactCount(int count) {
  String trim(double v) {
    final t = v >= 10 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    return t.endsWith('.0') ? t.substring(0, t.length - 2) : t;
  }
  if (count >= 1000000) return '${trim(count / 1000000)}M';
  if (count >= 1000) return '${trim(count / 1000)}K';
  return count.toString();
}

/// Client wave: five 2 px blue bars (5, 11, 7, 14, 8 px tall in a 15 px box), here a little
/// smaller so it sits on the 12 px line.
class _LevelBars extends StatelessWidget {
  const _LevelBars();

  static const _heights = [5.0, 11.0, 7.0, 14.0, 8.0];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 13.h,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < _heights.length; i++) ...[
            if (i > 0) SizedBox(width: 2.w),
            Container(
              width: 2.w,
              height: (_heights[i] * 0.85).h,
              decoration: BoxDecoration(
                color: const Color(0xFF00B8F4),
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Station logo (client logo17): 54 px, 3 px ring, 2 px page-colour gap, logo on white.
/// With an active status the ring is the story gradient while unseen and grey (#98A5B8) once seen,
/// and a tap opens the status; without one there is no ring and a tap opens the details.
/// TV rows use a rounded square (radius 16) instead of a circle.
class _StationLogo extends StatelessWidget {
  final StationModel station;
  final bool square;
  final VoidCallback? onFallbackTap;

  const _StationLogo({required this.station, this.square = false, this.onFallbackTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final logoUrl = ProfileController.resolveAvatarUrl(station.logo);
    final size = 54.w;
    final paper = isDark ? const Color(0xFF090C0E) : Colors.white;
    final outerRadius = square ? BorderRadius.circular(16.r) : null;
    final shape = square ? BoxShape.rectangle : BoxShape.circle;

    Widget logo(double radius) => Container(
          decoration: BoxDecoration(
            shape: shape,
            borderRadius: square ? BorderRadius.circular(radius) : null,
            color: Colors.white,
          ),
          clipBehavior: Clip.antiAlias,
          child: logoUrl.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: logoUrl,
                  fit: BoxFit.cover,
                  width: size,
                  height: size,
                  memCacheWidth: (size * MediaQuery.of(context).devicePixelRatio).round(),
                  placeholder: (context, url) => Icon(
                      square ? LucideIcons.tv : LucideIcons.radio, color: const Color(0xFF98A5B8), size: 22.w),
                  errorWidget: (context, url, error) => Icon(
                      square ? LucideIcons.tv : LucideIcons.radio, color: const Color(0xFF98A5B8), size: 22.w),
                )
              : Icon(square ? LucideIcons.tv : LucideIcons.radio, color: const Color(0xFF98A5B8), size: 24.w),
        );

    return Obx(() {
      final statuses = StationStatusLink.find(station.id);
      final hasStatus = statuses != null;
      final unseen = statuses?.hasUnviewed ?? false;
      final Widget child;
      if (hasStatus) {
        child = Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(3.w),
          decoration: BoxDecoration(
            shape: shape,
            borderRadius: outerRadius,
            gradient: unseen ? AppColors.ringGradient : null,
            color: unseen ? null : const Color(0xFF98A5B8),
          ),
          child: Container(
            padding: EdgeInsets.all(2.w),
            decoration: BoxDecoration(
              shape: shape,
              borderRadius: square ? BorderRadius.circular(13.r) : null,
              color: paper,
            ),
            child: logo(11.r),
          ),
        );
      } else {
        // No status: the logo fills the slot, with a hairline edge so white logos keep their shape
        child = Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            shape: shape,
            borderRadius: outerRadius,
            color: isDark ? const Color(0xFF2A3136) : colors.border,
          ),
          child: logo(15.r),
        );
      }
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (hasStatus && StationStatusLink.open(station.id)) return;
          onFallbackTap?.call();
        },
        child: child,
      );
    });
  }
}
