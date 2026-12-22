import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:studiopass/core/theme/chat_style.dart';

import '../controllers/challenge_controller.dart';
import '../screens/challenge_list_screen.dart';
import 'va_challenge_card.dart';

/// Challenge cards on a "challenges" channel page: live first, then upcoming
/// (at most two). Tapping a card opens the full list, which handles play,
/// paid entry and results.
class StationChallengesPreview extends StatefulWidget {
  final String stationId;
  final String stationName;

  const StationChallengesPreview({super.key, required this.stationId, required this.stationName});

  @override
  State<StationChallengesPreview> createState() => _StationChallengesPreviewState();
}

class _StationChallengesPreviewState extends State<StationChallengesPreview> {
  late final ChallengeController controller =
      Get.isRegistered<ChallengeController>() ? Get.find<ChallengeController>() : Get.put(ChallengeController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.fetchChallenges(widget.stationId));
  }

  void _openList() {
    Get.to(() => ChallengeListScreen(stationId: widget.stationId, stationName: widget.stationName))
        ?.then((_) {
      if (mounted) controller.fetchChallenges(widget.stationId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return Obx(() {
      final all = controller.challenges.where((c) => c.stationId == widget.stationId || c.stationId.isEmpty);
      final shown = [
        ...all.where((c) => c.status == 'active'),
        ...all.where((c) => c.status == 'scheduled'),
      ].take(2).toList();

      if (controller.isLoading.value && shown.isEmpty) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 24.h),
          child: Center(
            child: SizedBox(
              width: 24.w,
              height: 24.w,
              child: CircularProgressIndicator(strokeWidth: 2.w, color: AppColors.primary),
            ),
          ),
        );
      }

      if (shown.isEmpty) {
        // Nothing live or upcoming: one glass row into the list (past results live there)
        return GestureDetector(
          onTap: _openList,
          child: Container(
            padding: EdgeInsets.all(16.w),
            decoration: vaGlass(context, radius: 18.r),
            child: Row(
              children: [
                Container(
                  width: 44.w,
                  height: 44.w,
                  decoration: vaIconTile(context),
                  child: Icon(LucideIcons.trophy, size: 20.sp, color: ChatStyle.action),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('No live challenges right now',
                          style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600, color: colors.textPrimary)),
                      SizedBox(height: 2.h),
                      Text('See past challenges and results',
                          style: TextStyle(fontSize: 13.sp, color: colors.textSecondary)),
                    ],
                  ),
                ),
                Icon(LucideIcons.chevronRight, size: 18.sp, color: colors.textSecondary),
              ],
            ),
          ),
        );
      }

      return Column(
        children: [
          for (final c in shown)
            VaChallengeCard(challenge: c, hostName: widget.stationName, onTap: _openList),
        ],
      );
    });
  }
}
