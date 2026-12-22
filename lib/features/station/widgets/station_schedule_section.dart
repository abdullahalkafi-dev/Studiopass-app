import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/va_background.dart';

/// One programme in a station's weekly line-up.
class _ScheduleShow {
  final String name;
  final String description;
  final List<String> days;
  final String startTime;
  final String endTime;
  final String? presenterName;
  final String? presenterAvatar;

  _ScheduleShow({
    required this.name,
    required this.description,
    required this.days,
    required this.startTime,
    required this.endTime,
    this.presenterName,
    this.presenterAvatar,
  });

  factory _ScheduleShow.fromJson(Map<String, dynamic> j) {
    final p = j['presenter'];
    return _ScheduleShow(
      name: (j['name'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      days: (j['days'] as List? ?? []).map((d) => d.toString().toLowerCase()).toList(),
      startTime: (j['startTime'] ?? '').toString(),
      endTime: (j['endTime'] ?? '').toString(),
      presenterName: p is Map ? p['name']?.toString() : null,
      presenterAvatar: p is Map ? p['avatar']?.toString() : null,
    );
  }

  static int _minutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return 0;
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
  }

  int get startMin => _minutes(startTime);

  /// End in minutes; "00:00" or an end before the start means past midnight.
  int get endMin {
    final e = _minutes(endTime);
    return e <= startMin ? e + 24 * 60 : e;
  }

  bool isOnAirAt(int minute) => minute >= startMin && minute < endMin;
}

/// Weekly line-up for a radio or TV station: day chips and programme rows.
/// Times are station local time (East Africa Time, UTC+3).
class StationScheduleSection extends StatefulWidget {
  final String stationId;
  final Widget title;

  const StationScheduleSection({super.key, required this.stationId, required this.title});

  @override
  State<StationScheduleSection> createState() => _StationScheduleSectionState();
}

class _StationScheduleSectionState extends State<StationScheduleSection> {
  static const _dayKeys = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
  static const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  List<_ScheduleShow>? _shows;
  late int _selectedDay;

  DateTime get _eatNow => DateTime.now().toUtc().add(const Duration(hours: 3));

  @override
  void initState() {
    super.initState();
    _selectedDay = _eatNow.weekday - 1;
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await ApiService.get('/show/station/${widget.stationId}/schedule');
      final result = ApiService.handleResponse(res);
      final data = result['success'] == true ? result['data'] : null;
      if (!mounted) return;
      setState(() {
        _shows = data is List
            ? data.whereType<Map>().map((m) => _ScheduleShow.fromJson(Map<String, dynamic>.from(m))).toList()
            : <_ScheduleShow>[];
      });
    } catch (_) {
      if (mounted) setState(() => _shows = <_ScheduleShow>[]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shows = _shows;
    // Nothing to show: keep the page clean rather than an empty block.
    if (shows == null || shows.isEmpty) return const SizedBox.shrink();

    final colors = AppColorScheme.of(context);
    final dayKey = _dayKeys[_selectedDay];
    final dayShows = shows.where((s) => s.days.contains(dayKey)).toList()
      ..sort((a, b) => a.startMin.compareTo(b.startMin));
    final now = _eatNow;
    final isToday = _selectedDay == now.weekday - 1;
    final nowMin = now.hour * 60 + now.minute;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        widget.title,
        SizedBox(height: 12.h),
        SizedBox(
          height: 36.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 7,
            separatorBuilder: (_, _) => SizedBox(width: 8.w),
            itemBuilder: (context, i) {
              final selected = i == _selectedDay;
              final today = i == now.weekday - 1;
              return GestureDetector(
                onTap: () => setState(() => _selectedDay = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.symmetric(horizontal: 14.w),
                  alignment: Alignment.center,
                  decoration: selected
                      ? BoxDecoration(
                          gradient: AppColors.fireGradient,
                          borderRadius: BorderRadius.circular(999),
                        )
                      : vaGlass(context, radius: 999, shadow: false),
                  child: Text(
                    today ? 'Today' : _dayLabels[i],
                    style: TextStyle(
                      color: selected ? Colors.white : colors.textPrimary,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          width: double.infinity,
          decoration: vaGlass(context, radius: 20),
          padding: EdgeInsets.symmetric(vertical: 6.h),
          child: dayShows.isEmpty
              ? Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Text(
                    'No programmes listed for this day.',
                    style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < dayShows.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, thickness: 1, indent: 16.w, endIndent: 16.w, color: colors.textSecondary.withValues(alpha: 0.15)),
                      _row(context, colors, dayShows[i], isToday && dayShows[i].isOnAirAt(nowMin)),
                    ],
                  ],
                ),
        ),
        SizedBox(height: 6.h),
        Text(
          'Times shown in East Africa Time.',
          style: TextStyle(color: colors.textSecondary, fontSize: 12.sp),
        ),
        SizedBox(height: 24.h),
      ],
    );
  }

  Widget _row(BuildContext context, AppColorScheme colors, _ScheduleShow s, bool onAir) {
    final avatar = s.presenterAvatar;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 62.w,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.startTime,
                    style: TextStyle(color: colors.textPrimary, fontSize: 14.sp, fontWeight: FontWeight.w600)),
                Text(s.endTime, style: TextStyle(color: colors.textSecondary, fontSize: 12.sp)),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        s.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colors.textPrimary, fontSize: 15.sp, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (onAir) ...[
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          gradient: AppColors.fireGradient,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text('On air',
                            style: TextStyle(color: Colors.white, fontSize: 11.sp, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
                if (s.description.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    s.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.textSecondary, fontSize: 13.sp, height: 1.35),
                  ),
                ],
                if (s.presenterName != null && s.presenterName!.isNotEmpty) ...[
                  SizedBox(height: 6.h),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 10.r,
                        backgroundColor: colors.textSecondary.withValues(alpha: 0.2),
                        backgroundImage: (avatar != null && avatar.isNotEmpty)
                            ? NetworkImage(ApiEndpoints.minioImageUrl(avatar))
                            : null,
                        child: (avatar == null || avatar.isEmpty)
                            ? Icon(LucideIcons.user, size: 11.sp, color: colors.textSecondary)
                            : null,
                      ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          'with ${s.presenterName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colors.textPrimary, fontSize: 13.sp),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
