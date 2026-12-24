import 'package:studiopass/core/utils/app_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:studiopass/core/models/status_model.dart';
import '../controllers/status_controller.dart';
import 'status_viewer_screen.dart';

class StatusListScreen extends GetView<StatusController> {
  const StatusListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    // Ensure controller is initialized
    if (!Get.isRegistered<StatusController>()) {
      Get.lazyPut<StatusController>(() => StatusController());
    }

    // Fetch feed on first build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.stationStatuses.isEmpty && !controller.isLoading.value) {
        controller.fetchFeed();
      }
    });

    // VA1: big title on the gradient page, a "Latest" strip of preview tiles, then row cards
    return Scaffold(
      backgroundColor: Colors.transparent, // VA1: MainScreen paints the page background
      body: VaBackground(
        child: Column(
        children: [
          // Client header: "Status" in Space Grotesk 600 28. (His round kebab button opens status
          // settings, which we don't have, so it is left out.)
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 4.h),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Status',
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    fontSize: 28.sp,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.6,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          // Status list
          Expanded(
            child: Obx(() {
              return StateView(
                state: controller.feedState.value,
                // Muted stations keep the page, so they can be unmuted when nothing else is left
                hasContent: controller.hasVisibleStations || controller.mutedStations.isNotEmpty,
                skeleton: AppSkeletons.status(),
                errorMessage: controller.feedError.value,
                onRetry: () => controller.fetchFeed(),
                empty: _buildEmptyFeed(context, colors),
                content: RefreshIndicator(
                onRefresh: () => controller.fetchFeed(withMutes: true),
                color: AppColors.primary,
                child: !controller.hasVisibleStations && controller.mutedStations.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                          Column(
                            children: [
                              Icon(LucideIcons.circleDashed, size: 44.w, color: colors.textSecondary),
                              SizedBox(height: 12.h),
                              Text(
                                'No status updates',
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.w600,
                                  color: colors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                'Pull down to refresh',
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    : _buildFeed(context, colors),
                ),
              );
            }),
          ),
        ],
      ),
      ),
    );
  }

  /// Client feed: "Latest" title (gradient bar), a strip of 111x164 tiles, then
  /// "Recent updates" (something unseen) and "Viewed updates" (all seen) as glass rows.
  Widget _buildFeed(BuildContext context, AppColorScheme colors) {
    final all = controller.stationStatuses;
    final recent = <int>[];
    final viewed = <int>[];
    for (var i = 0; i < all.length; i++) {
      if (controller.isStationMuted(all[i].station.id)) continue;
      (all[i].hasUnviewed ? recent : viewed).add(i);
    }
    Widget rows(List<int> indexes) => Column(
          children: [
            for (final i in indexes)
              Padding(
                padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 8.h),
                child: _buildStationItem(context, colors, all[i], i),
              ),
          ],
        );
    final latest = [...recent, ...viewed]..sort();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(top: 8.h, bottom: 24.h),
      children: [
        if (latest.isNotEmpty)
          _LatestStrip(
            itemCount: latest.length,
            itemBuilder: (context, index) => _buildLatestTile(context, colors, all[latest[index]], latest[index]),
          )
        else
          Padding(
            padding: EdgeInsets.fromLTRB(18.w, 40.h, 18.w, 20.h),
            child: const EmptyState(
              icon: LucideIcons.circleDashed,
              title: 'No status updates',
              subtitle: 'Muted stations are listed below.',
            ),
          ),
        if (recent.isNotEmpty) ...[
          _sectionLabel(colors, 'Recent updates'),
          rows(recent),
        ],
        if (viewed.isNotEmpty) ...[
          _sectionLabel(colors, 'Viewed updates'),
          rows(viewed),
        ],
        if (controller.mutedStations.isNotEmpty) ..._buildMuted(context, colors),
        // Client footer note under the feed
        Padding(
          padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 0),
          child: Text(
            'Updates disappear after 24 hours.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5.sp, color: colors.textSecondary),
          ),
        ),
      ],
    );
  }

  /// "Muted updates (2)": opens to the muted stations, each with Unmute.
  List<Widget> _buildMuted(BuildContext context, AppColorScheme colors) {
    final muted = controller.mutedStations;
    final open = controller.showMutedStations.value;
    return [
      Semantics(
        button: true,
        expanded: open,
        child: InkWell(
          onTap: controller.showMutedStations.toggle,
          child: Padding(
            padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 12.h),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Muted updates (${muted.length})',
                    style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w500, color: colors.textSecondary),
                  ),
                ),
                Icon(open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 18.sp, color: colors.textSecondary),
              ],
            ),
          ),
        ),
      ),
      if (open)
        for (final m in muted)
          Padding(
            key: ValueKey('muted_${m.station.id}'),
            padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 8.h),
            child: _buildMutedRow(context, colors, m.station),
          ),
    ];
  }

  Widget _buildMutedRow(BuildContext context, AppColorScheme colors, StationInfo station) {
    final logo = station.logo ?? '';
    return Container(
      padding: EdgeInsets.fromLTRB(13.w, 9.h, 6.w, 9.h),
      decoration: vaGlass(context, radius: 18.r),
      child: Row(
        children: [
          SizedBox(
            width: 42.w,
            height: 42.w,
            child: ClipOval(
              child: logo.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: _resolveMinioUrl(logo),
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => _buildDefaultAvatar(colors),
                    )
                  : _buildDefaultAvatar(colors),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              station.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w500, color: colors.textPrimary),
            ),
          ),
          TextButton(
            onPressed: () async {
              final error = await controller.setStationMuted(station, false);
              if (error != null) Get.snackbar('Could not unmute', error);
            },
            child: Text('Unmute', style: TextStyle(color: colors.accentText, fontSize: 14.sp, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  /// Client head11: 14 px, weight 500, muted, 21 px above and 8 px below.
  Widget _sectionLabel(AppColorScheme colors, String text) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18.w, 21.h, 18.w, 8.h),
      child: Text(
        text,
        style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w500, color: colors.textSecondary),
      ),
    );
  }

  void _open(int index) {
    controller.selectStation(index);
    Get.to(
      () => const StatusViewerScreen(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 200),
    );
  }

  /// Client story15 tile: 111x164, radius 18, the status picture (or its text on the blue
  /// #12669D -> #171446 card) under a dark top-and-bottom fade, a 31 px logo with a 2 px white
  /// border (orange outline while unseen) at the top, the name (13) and time (11) at the bottom.
  Widget _buildLatestTile(BuildContext context, AppColorScheme colors, StationWithStatuses item, int index) {
    final latest = item.latestStatus;
    final picture = (latest?.thumbnail != null && latest!.thumbnail!.isNotEmpty)
        ? latest.thumbnail!
        : (latest != null && latest.hasMedia && !latest.isVideo && (latest.media ?? '').isNotEmpty)
            ? latest.media!
            : null;
    final logo = item.station.logo;
    final width = 111.w;
    return GestureDetector(
      onTap: () => _open(index),
      child: Container(
        width: width,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18.r),
          gradient: const LinearGradient(
            begin: Alignment(-0.5, -1),
            end: Alignment(0.5, 1),
            colors: [Color(0xFF12669D), Color(0xFF171446)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (picture != null)
              CachedNetworkImage(
                imageUrl: _resolveMinioUrl(picture),
                fit: BoxFit.cover,
                memCacheWidth: (width * MediaQuery.of(context).devicePixelRatio).round(),
                errorWidget: (context, url, error) => const SizedBox.shrink(),
              )
            else
              Padding(
                padding: EdgeInsets.fromLTRB(11.w, 50.w, 11.w, 46.w),
                child: Text(
                  latest?.content ?? '',
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: 13.sp, fontWeight: FontWeight.w500, height: 1.25),
                ),
              ),
            // Client overlay: linear-gradient(180deg, #03091D44, transparent 35%, #020A1DEC)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x4403091D), Color(0x0003091D), Color(0xEC020A1D)],
                  stops: [0.0, 0.35, 1.0],
                ),
              ),
            ),
            Positioned(
              top: 9.w,
              left: 9.w,
              child: Container(
                padding: EdgeInsets.all(item.hasUnviewed ? 2.w : 0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.hasUnviewed ? const Color(0xFFFF7622) : null,
                ),
                child: Container(
                  width: 31.w,
                  height: 31.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: Colors.white, width: 2.w),
                  ),
                  child: ClipOval(
                    child: logo != null && logo.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: _resolveMinioUrl(logo),
                            fit: BoxFit.cover,
                            errorWidget: (context, url, error) => _buildDefaultAvatar(colors, small: true),
                          )
                        : _buildDefaultAvatar(colors, small: true),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 11.w,
              right: 9.w,
              bottom: 11.w,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.station.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white, fontSize: 13.sp, fontWeight: FontWeight.w500, height: 1.25),
                  ),
                  if (latest != null)
                    Text(
                      formatDayTime(latest.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: const Color(0xFFEEF6FF), fontSize: 11.sp),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Loaded fine, nobody has posted: pull-to-refresh still works on this screen.
  Widget _buildEmptyFeed(BuildContext context, AppColorScheme colors) {
    return RefreshIndicator(
      onRefresh: () => controller.fetchFeed(),
      color: AppColors.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          const EmptyState(
            icon: LucideIcons.circleDashed,
            title: 'No status updates',
            subtitle: 'New updates from stations appear here. Pull down to refresh.',
          ),
        ],
      ),
    );
  }

  Widget _buildStationItem(
    BuildContext context,
    AppColorScheme colors,
    StationWithStatuses stationStatus,
    int index,
  ) {
    final station = stationStatus.station;
    final latestStatus = stationStatus.latestStatus;
    final timeStr = latestStatus != null ? formatDayTime(latestStatus.createdAt) : '';

    // Viewed vs Unviewed ring distinction:
    // If ANY status is unviewed -> active colored ring
    // If ALL statuses viewed -> subtle grey ring
    // VA1: orange-pink ring while something is unseen, grey once all are seen (client design)
    final hasUnviewed = stationStatus.hasUnviewed;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isLatestVideo = latestStatus?.isVideo ?? false;
    final previewImage = (latestStatus?.thumbnail != null && latestStatus!.thumbnail!.isNotEmpty)
        ? latestStatus.thumbnail!
        : (latestStatus != null && latestStatus.hasMedia && !latestStatus.isVideo && latestStatus.media != null && latestStatus.media!.isNotEmpty)
            ? latestStatus.media!
            : (station.logo != null && station.logo!.isNotEmpty ? station.logo! : null);

    // Client strow11: glass row radius 18, padding 11/13, gap 12; ring solid #FF7622 while
    // something is unseen, #98A5B8 once all are seen, 3 px ring + 3 px page-colour gap, photo 48.
    final paper = isDark ? const Color(0xFF090C0E) : Colors.white;
    return GestureDetector(
      onTap: () => _open(index),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 11.h),
        decoration: vaGlass(context, radius: 18.r),
        child: Row(
          children: [
            // Avatar with ring and video badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 54.w,
                  height: 54.w,
                  padding: EdgeInsets.all(3.w),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasUnviewed ? const Color(0xFFFF7622) : const Color(0xFF98A5B8),
                  ),
                  child: Container(
                    padding: EdgeInsets.all(3.w),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: paper),
                    child: ClipOval(
                      child: previewImage != null
                          ? CachedNetworkImage(
                              imageUrl: _resolveMinioUrl(previewImage),
                              fit: BoxFit.cover,
                              memCacheWidth: (48.w * MediaQuery.of(context).devicePixelRatio).round(),
                              errorWidget: (context, url, error) => _buildDefaultAvatar(colors),
                            )
                          : _buildDefaultAvatar(colors),
                    ),
                  ),
                ),
                if (isLatestVideo)
                  Positioned(
                    right: -2.w,
                    bottom: -2.w,
                    child: Container(
                      padding: EdgeInsets.all(3.w),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: paper, width: 1.5.w),
                      ),
                      child: Icon(LucideIcons.play, size: 10.w, color: const Color(0xFF021320)),
                    ),
                  ),
              ],
            ),
            SizedBox(width: 12.w),
            // Name and time
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          station.name,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.3,
                            color: colors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (station.isActive) ...[
                        SizedBox(width: 6.w),
                        Icon(Icons.verified, size: 15.w, color: const Color(0xFF009FEB)),
                      ],
                    ],
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    timeStr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: isDark ? const Color(0xFFC6D0D6) : colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            // Status count indicator
            if (stationStatus.statuses.length > 1)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: vaIconTile(context),
                child: Text(
                  '${stationStatus.statuses.length}',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFF6ED8FF) : colors.accentText,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultAvatar(AppColorScheme colors, {bool small = false}) {
    return Container(
      color: colors.surface,
      child: Icon(
        LucideIcons.radio,
        size: small ? 16.w : 26.w,
        color: colors.textSecondary,
      ),
    );
  }

  String _resolveMinioUrl(String path) {
    return ApiEndpoints.minioImageUrl(path);
  }
}

/// "Latest" title with the client's round › button, which moves the tile strip
/// two tiles along (back to the start once it reaches the end).
class _LatestStrip extends StatefulWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  const _LatestStrip({required this.itemCount, required this.itemBuilder});

  @override
  State<_LatestStrip> createState() => _LatestStripState();
}

class _LatestStripState extends State<_LatestStrip> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _next() {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    final atEnd = pos.pixels >= pos.maxScrollExtent - 4;
    final target = atEnd ? 0.0 : (pos.pixels + 232.w).clamp(0.0, pos.maxScrollExtent);
    _scroll.animateTo(target, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 12.h),
          child: Row(
            children: [
              const Expanded(child: VaSectionTitle('Latest')),
              if (widget.itemCount > 3)
                Semantics(
                  button: true,
                  label: 'More updates',
                  child: GestureDetector(
                    onTap: _next,
                    child: Container(
                      width: 34.w,
                      height: 34.w,
                      decoration: vaGlass(context, circle: true, shadow: false),
                      child: Icon(LucideIcons.chevronRight, size: 18.sp, color: colors.textPrimary),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 164.w,
          child: ListView.separated(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 18.w),
            itemCount: widget.itemCount,
            separatorBuilder: (context, index) => SizedBox(width: 10.w),
            itemBuilder: widget.itemBuilder,
          ),
        ),
      ],
    );
  }
}
