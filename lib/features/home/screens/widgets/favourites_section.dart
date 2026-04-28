import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class FavouritesSection extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const FavouritesSection({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Favourites',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16.h),
        SizedBox(
          height: 100.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (context, index) => SizedBox(width: 16.w),
            itemBuilder: (context, index) {
              final item = items[index];
              return Container(
                width: 100.w,
                height: 100.h,
                decoration: BoxDecoration(
                  color: item['bgColor'] == 'yellow' ? const Color(0xFFFFEB3B) : Colors.white,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                clipBehavior: Clip.antiAlias,
                padding: EdgeInsets.all(item['padding'] == 'none' ? 0 : 12.w),
                child: Image.network(
                  item['logoUrl']!,
                  fit: item['fit'] == 'cover' ? BoxFit.cover : BoxFit.contain,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
