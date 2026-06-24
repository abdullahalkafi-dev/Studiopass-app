import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/models/station_model.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/broadcast_favourite_card.dart';

class FavouritesSection extends StatelessWidget {
  final List<StationModel> items;
  const FavouritesSection({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final colors = AppColorScheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Favourites',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 8.h),
        SizedBox(
          height: 100.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (context, index) => SizedBox(width: 16.w),
            itemBuilder: (context, index) {
              return BroadcastFavouriteCard(
                station: items[index],
                onTap: () => Get.toNamed(
                  AppRoutes.stationDetail,
                  arguments: items[index],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
