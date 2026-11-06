import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:studiopass/core/services/connectivity_service.dart';
import 'package:studiopass/core/theme/app_colors.dart';

/// One state per list instead of "isLoading + list.isEmpty + hasError" combinations.
///
/// - initial / loading: nothing to show yet            -> skeleton
/// - refreshing:        content is shown, reloading     -> content + thin progress bar (never a skeleton)
/// - loaded:            content                          -> content
/// - empty:             loaded fine, nothing there       -> empty state
/// - error:             failed and nothing to show       -> error state with Retry
///                      (failed but content exists       -> keep the content, small "couldn't refresh" strip)
enum LoadState { initial, loading, refreshing, loaded, empty, error }

// ─── Skeleton primitives ─────────────────────────────────────────────────────

/// Paints the white shapes inside [child] with a moving highlight, in the active theme's colours.
class SkeletonShimmer extends StatelessWidget {
  final Widget child;
  const SkeletonShimmer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = colors.skeleton;
    final highlight = Color.lerp(base, Colors.white, isDark ? 0.10 : 0.60)!;
    return Shimmer.fromColors(baseColor: base, highlightColor: highlight, child: child);
  }
}

/// A grey placeholder block. Must live inside a [SkeletonShimmer] (it is white until shimmered).
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  final bool circle;

  const SkeletonBox({super.key, this.width, required this.height, this.radius = 6, this.circle = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: circle ? height : width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

/// Ready-made skeletons that match the real layouts, so nothing jumps when the data arrives.
class AppSkeletons {
  AppSkeletons._();

  static Widget _list(int count, Widget Function(int) item, {EdgeInsets? padding}) {
    return SkeletonShimmer(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding ?? EdgeInsets.zero,
        itemCount: count,
        itemBuilder: (_, i) => item(i),
      ),
    );
  }

  /// Chat list / call history rows: avatar, two text lines, a time.
  static Widget conversationList({int count = 8}) => _list(
        count,
        (_) => Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
          child: Row(
            children: [
              SkeletonBox(height: 56.r, circle: true),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 150.w, height: 14.h),
                    SizedBox(height: 8.h),
                    SkeletonBox(width: 220.w, height: 12.h),
                  ],
                ),
              ),
              SizedBox(width: 12.w),
              SkeletonBox(width: 32.w, height: 10.h),
            ],
          ),
        ),
      );

  /// Station cards on Home.
  static Widget stationList({int count = 6}) => _list(
        count,
        (_) => Padding(
          padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 8.h),
          child: SkeletonBox(height: 84.h, radius: 14.r),
        ),
        padding: EdgeInsets.only(top: 4.h),
      );

  /// Alternating incoming / outgoing bubbles for a chat thread.
  static Widget chatThread({int count = 7}) => SkeletonShimmer(
        child: ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          itemCount: count,
          itemBuilder: (_, i) {
            final mine = i.isOdd;
            return Align(
              alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: SkeletonBox(width: (mine ? 170 : 220).w - (i % 3) * 20.w, height: (i % 3 == 0 ? 54 : 38).h, radius: 16.r),
              ),
            );
          },
        ),
      );

  /// Generic rows with a leading block (notifications, statements, polls...).
  static Widget rows({int count = 7, double leading = 44}) => _list(
        count,
        (_) => Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
          child: Row(
            children: [
              SkeletonBox(height: leading.r, circle: true),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 180.w, height: 14.h),
                    SizedBox(height: 8.h),
                    SkeletonBox(height: 12.h),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  /// Cards (polls, challenges, status posts).
  static Widget cards({int count = 4, double height = 110}) => _list(
        count,
        (_) => Padding(
          padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
          child: SkeletonBox(height: height.h, radius: 14.r),
        ),
        padding: EdgeInsets.only(top: 8.h),
      );

  /// Row of story circles + two cards (Status tab).
  static Widget status() => SkeletonShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
              child: Row(
                children: List.generate(
                  5,
                  (_) => Padding(padding: EdgeInsets.only(right: 12.w), child: SkeletonBox(height: 64.r, circle: true)),
                ),
              ),
            ),
            for (var i = 0; i < 2; i++)
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
                child: SkeletonBox(height: 200.h, radius: 16.r),
              ),
          ],
        ),
      );
}

// ─── Error / empty ───────────────────────────────────────────────────────────

class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const ErrorState({super.key, this.message = "Couldn't load this. Check your connection and try again.", this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 48.r, color: colors.textSecondary.withValues(alpha: 0.6)),
            SizedBox(height: 12.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textSecondary, fontSize: 14.sp, height: 1.4),
            ),
            if (onRetry != null) ...[
              SizedBox(height: 16.h),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48.r, color: colors.textSecondary.withValues(alpha: 0.45)),
            SizedBox(height: 12.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textPrimary, fontSize: 16.sp, fontWeight: FontWeight.w600),
            ),
            if (subtitle != null) ...[
              SizedBox(height: 6.h),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textSecondary, fontSize: 13.sp, height: 1.4),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: 16.h),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Thin strip shown while content that is already on screen is being reloaded.
class RefreshingBar extends StatelessWidget {
  final bool active;
  const RefreshingBar({super.key, required this.active});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 2,
      child: active ? const LinearProgressIndicator(minHeight: 2) : null,
    );
  }
}

/// "Couldn't refresh" strip: shown instead of an error screen when data is already on screen.
class StaleStrip extends StatelessWidget {
  final VoidCallback? onRetry;
  final String message;
  const StaleStrip({super.key, this.onRetry, this.message = "Couldn't refresh. Showing saved data."});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      color: Colors.orange.withValues(alpha: 0.12),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 14.r, color: Colors.orange),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colors.textSecondary, fontSize: 12.sp),
            ),
          ),
          if (onRetry != null)
            GestureDetector(
              onTap: onRetry,
              child: Text('Retry', style: TextStyle(color: Colors.orange, fontSize: 12.sp, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

/// Picks what to draw for a [LoadState]. Content stays visible whenever it exists.
class StateView extends StatelessWidget {
  final LoadState state;
  final bool hasContent;
  final Widget skeleton;
  final Widget content;
  final Widget empty;
  final String? errorMessage;
  final VoidCallback? onRetry;

  const StateView({
    super.key,
    required this.state,
    required this.hasContent,
    required this.skeleton,
    required this.content,
    required this.empty,
    this.errorMessage,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    // Data on screen always wins: a failed refresh must not replace it with an error screen
    if (hasContent) {
      return Column(
        children: [
          RefreshingBar(active: state == LoadState.refreshing || state == LoadState.loading),
          if (state == LoadState.error) StaleStrip(onRetry: onRetry),
          Expanded(child: content),
        ],
      );
    }
    switch (state) {
      case LoadState.initial:
      case LoadState.loading:
        return skeleton;
      case LoadState.error:
        return ErrorState(message: errorMessage ?? "Couldn't load this. Check your connection and try again.", onRetry: onRetry);
      case LoadState.empty:
      case LoadState.loaded:
      case LoadState.refreshing:
        return empty;
    }
  }
}

// ─── Connection banner ───────────────────────────────────────────────────────

/// "No connection" / "Slow connection" strip. Reads the measured reachability, not just Wi-Fi state.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<ConnectivityService>()) return const SizedBox.shrink();
    final service = ConnectivityService.to;
    return Obx(() {
      final offline = !service.isOnline.value;
      final slow = service.isSlow.value;
      if (!offline && !slow) return const SizedBox.shrink();
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
        color: offline ? const Color(0xFFB3261E) : const Color(0xFFB26A00),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(offline ? Icons.wifi_off_rounded : Icons.network_check_rounded, size: 14.r, color: Colors.white),
            SizedBox(width: 8.w),
            Text(
              offline ? 'No connection. Showing saved data.' : 'Slow connection. This may take longer.',
              style: TextStyle(color: Colors.white, fontSize: 12.sp, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    });
  }
}

// ─── Images ──────────────────────────────────────────────────────────────────

/// Network image with a disk cache, a skeleton while loading, and an icon when it cannot load.
/// The decoded size follows the displayed size, so a 40 px avatar no longer decodes a 2000 px photo.
class AppNetworkImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? fallback;
  final IconData fallbackIcon;

  const AppNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallback,
    this.fallbackIcon = Icons.image_outlined,
  });

  Widget _fallback(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return fallback ??
        Container(
          width: width,
          height: height,
          color: colors.border,
          alignment: Alignment.center,
          child: Icon(fallbackIcon, color: colors.textSecondary, size: ((width ?? height ?? 40) * 0.5).clamp(16.0, 48.0)),
        );
  }

  @override
  Widget build(BuildContext context) {
    final address = url ?? '';
    Widget image;
    if (address.isEmpty) {
      image = _fallback(context);
    } else {
      final dpr = MediaQuery.of(context).devicePixelRatio;
      image = CachedNetworkImage(
        imageUrl: address,
        width: width,
        height: height,
        fit: fit,
        memCacheWidth: (width != null && width!.isFinite) ? (width! * dpr).round() : null,
        fadeInDuration: const Duration(milliseconds: 150),
        placeholder: (_, _) => SkeletonShimmer(child: SkeletonBox(width: width, height: height ?? 40)),
        errorWidget: (_, _, _) => _fallback(context),
      );
    }
    if (borderRadius != null) {
      image = ClipRRect(borderRadius: borderRadius!, child: image);
    }
    return image;
  }
}

/// Round avatar (station logo, profile photo) built on [AppNetworkImage].
class AppAvatar extends StatelessWidget {
  final String? url;
  final double radius;
  final IconData fallbackIcon;
  const AppAvatar({super.key, required this.url, required this.radius, this.fallbackIcon = Icons.person});

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    return ClipOval(
      child: AppNetworkImage(
        url: url,
        width: size,
        height: size,
        fallbackIcon: fallbackIcon,
      ),
    );
  }
}
