import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_colors.dart';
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
    final colors = AppColorScheme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100.w,
        height: 100.h,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20.r),
        ),
        clipBehavior: Clip.antiAlias,
        child: station.logo != null && station.logo!.isNotEmpty
            ? Image.network(
                station.logo!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    Icon(Icons.radio, color: colors.textSecondary, size: 40.w),
              )
            : Icon(Icons.radio, color: colors.textSecondary, size: 40.w),
      ),
    );
  }
}
