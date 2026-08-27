import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../../controllers/home_controller.dart';

class HomeCategories extends GetView<HomeController> {
  const HomeCategories({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Row(
        children: [
          _buildCategory(
            context,
            'Radios',
            controller.selectedCategoryIndex.value == 0,
            0,
          ),
          SizedBox(width: 6.w),
          _buildCategory(
            context,
            'TVs',
            controller.selectedCategoryIndex.value == 1,
            1,
          ),
          SizedBox(width: 6.w),
          _buildCategory(
            context,
            'Channels',
            controller.selectedCategoryIndex.value == 2,
            2,
          ),
          SizedBox(width: 6.w),
          _buildCategory(
            context,
            'Followed',
            controller.selectedCategoryIndex.value == 3,
            3,
          ),
        ],
      ),
    );
  }

  Widget _buildCategory(BuildContext context, String label, bool isSelected, int index) {
    final colors = AppColorScheme.of(context);

    return Expanded(
      child: GestureDetector(
        onTap: () => controller.changeCategoryIndex(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(vertical: 7.h),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withOpacity(0.15)
                : Colors.transparent,
            border: Border.all(
              color: isSelected ? AppColors.primary : colors.border.withOpacity(0.4),
              width: isSelected ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isSelected ? colors.textPrimary : colors.textSecondary,
              fontSize: 13.sp,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
