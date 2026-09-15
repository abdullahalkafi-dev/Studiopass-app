import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/core/widgets/broadcast_item_card.dart';
import 'package:studiopass/core/routes/app_routes.dart';

class StationsSection extends StatelessWidget {
  final String? title;
  final List<StationModel> stations;
  final Function(String stationId)? onFollowTap;
  final Function(StationModel station)? onMessageTap;
  final bool showTypeBadge;

  const StationsSection({
    super.key,
    this.title,
    required this.stations,
    this.onFollowTap,
    this.onMessageTap,
    this.showTypeBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    if (stations.isEmpty) return const SizedBox.shrink();
    final colors = AppColorScheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null && title!.isNotEmpty) ...[
          Text(
            title!,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6.h),
        ],
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: stations.length,
          separatorBuilder: (context, index) => SizedBox(height: 8.h),
          itemBuilder: (context, index) {
            final station = stations[index];
            return BroadcastItemCard(
              station: station,
              showTypeBadge: showTypeBadge,
              onTap: onMessageTap != null
                  ? () => onMessageTap!(station)
                  : () => Get.toNamed(AppRoutes.stationDetail, arguments: station),
              onDetailsTap: () => Get.toNamed(
                AppRoutes.stationDetail,
                arguments: station,
              ),
              onFollowTap: onFollowTap != null
                  ? () => onFollowTap!(station.id)
                  : null,
              onMessageTap: onMessageTap != null
                  ? () => onMessageTap!(station)
                  : null,
            );
          },
        ),
      ],
    );
  }
}
