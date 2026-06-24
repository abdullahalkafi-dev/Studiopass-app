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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildCategory(
            context,
            'Radios',
            controller.selectedCategoryIndex.value == 0,
            0,
          ),
          _buildCategory(context, 'TVs', controller.selectedCategoryIndex.value == 1, 1),
          _buildCategory(
            context,
            'Channels',
            controller.selectedCategoryIndex.value == 2,
            2,
          ),
        ],
      ),
    );
  }

  Widget _buildCategory(BuildContext context, String label, bool isSelected, int index) {
    final colors = AppColorScheme.of(context);

    return GestureDetector(
      onTap: () => controller.changeCategoryIndex(index),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withOpacity(0.15)
              : Colors.transparent,
          border: isSelected
              ? Border.all(color: AppColors.primary, width: 2)
              : null,
          borderRadius: BorderRadius.circular(30.r),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? colors.textPrimary : colors.textSecondary,
            fontSize: 16.sp,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
