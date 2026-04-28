import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../models/broadcast_model.dart';

class BroadcastFavouriteCard extends StatelessWidget {
  final BroadcastModel broadcast;
  final VoidCallback? onTap;

  const BroadcastFavouriteCard({
    super.key,
    required this.broadcast,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    bool useCover = broadcast.type == 'tv' || broadcast.type == 'channel';
    bool isSimba = broadcast.name.toUpperCase().contains('SIMBA');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100.w,
        height: 100.h,
        decoration: BoxDecoration(
          color: isSimba ? const Color(0xFFFFEB3B) : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
        ),
        clipBehavior: Clip.antiAlias,
        padding: EdgeInsets.all(useCover ? 0 : 12.w),
        child: Image.network(
          broadcast.logo,
          fit: useCover ? BoxFit.cover : BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, color: Colors.grey),
        ),
      ),
    );
  }
}
