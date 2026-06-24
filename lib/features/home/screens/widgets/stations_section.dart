import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/core/widgets/broadcast_item_card.dart';

class StationsSection extends StatelessWidget {
  final String title;
  final List<StationModel> stations;
  final Function(String stationId)? onFollowTap;

  const StationsSection({
    super.key,
    required this.title,
    required this.stations,
    this.onFollowTap,
  });

  @override
  Widget build(BuildContext context) {
    if (stations.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 8.h),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: stations.length,
          separatorBuilder: (context, index) => SizedBox(height: 16.h),
          itemBuilder: (context, index) {
            final station = stations[index];
            return BroadcastItemCard(
              station: station,
              actionText: 'Message',
              onFollowTap: onFollowTap != null
                  ? () => onFollowTap!(station.id)
                  : null,
            );
          },
        ),
      ],
    );
  }
}
