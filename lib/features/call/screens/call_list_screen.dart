import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import '../controllers/call_controller.dart';

class CallListScreen extends StatefulWidget {
  const CallListScreen({super.key});

  @override
  State<CallListScreen> createState() => _CallListScreenState();
}

class _CallListScreenState extends State<CallListScreen> {
  List<Map<String, dynamic>> _calls = [];
  bool _isLoading = true;
  bool _isFetching = false;
  String? _error;
  int _page = 1;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchCalls();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (_hasMore && !_isFetching) {
        _fetchCalls();
      }
    }
  }

  Future<void> _fetchCalls({bool refresh = false}) async {
    if (refresh) {
      _page = 1;
      _hasMore = true;
    }
    if (!_hasMore || _isFetching) return;
    _isFetching = true;

    try {
      setState(() {
        if (_page == 1) _isLoading = true;
        _error = null;
      });

      final response = await ApiService.get(
        '${ApiEndpoints.callHistory}?page=$_page&limit=20',
      );
      final result = ApiService.handleResponse(response);

      if (result['success'] == true) {
        final data = result['data'] as List? ?? [];
        final meta = result['meta'];
        setState(() {
          if (_page == 1) _calls = [];
          _calls.addAll(data.cast<Map<String, dynamic>>());
          _hasMore = meta != null && _page < (meta['totalPage'] ?? 1);
          _page++;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to load calls';
        _isLoading = false;
      });
    } finally {
      _isFetching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Row(
                children: [
                  Text(
                    'Calls',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            // Call list
            Expanded(
              child: _buildBody(colors),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(dynamic colors) {
    if (_isLoading && _calls.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_error != null && _calls.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48.r, color: colors.textSecondary),
            SizedBox(height: 12.h),
            Text(_error!, style: TextStyle(color: colors.textSecondary, fontSize: 14.sp)),
            SizedBox(height: 16.h),
            TextButton(
              onPressed: () => _fetchCalls(refresh: true),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_calls.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.phone_outlined, size: 48.r, color: colors.textSecondary),
            SizedBox(height: 12.h),
            Text(
              'No calls yet',
              style: TextStyle(color: colors.textSecondary, fontSize: 16.sp),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _fetchCalls(refresh: true),
      color: AppColors.primary,
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        itemCount: _calls.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _calls.length) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(16.r),
                child: CircularProgressIndicator(strokeWidth: 2.r),
              ),
            );
          }

          final call = _calls[index];
          return _buildCallItem(call, colors);
        },
      ),
    );
  }

  Widget _buildCallItem(Map<String, dynamic> call, dynamic colors) {
    final station = call['station'] as Map<String, dynamic>?;
    final stationName = station?['name'] ?? 'Unknown Station';
    final status = call['status'] ?? 'unknown';
    final startedAt = call['startedAt'] ?? '';
    final duration = ((call['duration'] ?? 0) as num).toInt();
    final creditsUsed = call['creditsUsed'] ?? 0;

    final statusColor = switch (status) {
      'answered' => Colors.green,
      'missed' => Colors.orange,
      'cancelled' => Colors.red,
      'queued' => Colors.blue,
      _ => colors.textSecondary,
    };

    final statusLabel = switch (status) {
      'answered' => 'Answered',
      'completed' => 'completed',
      'missed' => 'Missed',
      'cancelled' => 'Cancelled',
      'queued' => 'Queued',
      _ => status,
    };

    final durationText = duration > 0
        ? '${(duration ~/ 60).toString().padLeft(2, '0')}:${(duration % 60).toString().padLeft(2, '0')}'
        : '--:--';

    // Format date
    String timeStr = '';
    if (startedAt.isNotEmpty) {
      try {
        final dt = DateTime.parse(startedAt).toLocal();
        final h = dt.hour;
        final m = dt.minute.toString().padLeft(2, '0');
        final period = h >= 12 ? 'PM' : 'AM';
        final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
        timeStr = '${dt.day}/${dt.month}/${dt.year} $h12:$m $period';
      } catch (_) {
        timeStr = startedAt;
      }
    }

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: colors.border, width: 0.5),
      ),
      child: Row(
        children: [
          // Station avatar
          Container(
            width: 40.r,
            height: 40.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.1),
            ),
            child: Icon(Icons.phone, size: 18.r, color: AppColors.primary),
          ),
          SizedBox(width: 12.w),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stationName,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2.h),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      durationText,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12.sp,
                        fontFamily: 'JetBrains Mono',
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      status == 'cancelled' || status == 'missed'
                          ? 'Refunded'
                          : '$creditsUsed credits',
                      style: TextStyle(
                        color: status == 'cancelled' || status == 'missed'
                            ? Colors.green
                            : colors.textSecondary,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Status + time
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  timeStr,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 10.sp,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
