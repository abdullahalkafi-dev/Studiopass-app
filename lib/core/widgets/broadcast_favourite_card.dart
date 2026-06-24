import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../models/station_model.dart';

class BroadcastFavouriteCard extends StatelessWidget {
  final StationModel station;
  final VoidCallback? onTap;

  const BroadcastFavouriteCard({
    super.key,
    required this.station,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100.w,
        height: 100.h,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
        ),
        clipBehavior: Clip.antiAlias,
        child: station.logo != null && station.logo!.isNotEmpty
            ? Image.network(
                station.logo!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    Icon(Icons.radio, color: Colors.grey[400], size: 40.w),
              )
            : Icon(Icons.radio, color: Colors.grey[400], size: 40.w),
      ),
    );
  }
}
