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
            'Radios',
            controller.selectedCategoryIndex.value == 0,
            0,
          ),
          _buildCategory('TVs', controller.selectedCategoryIndex.value == 1, 1),
          _buildCategory(
            'Channels',
            controller.selectedCategoryIndex.value == 2,
            2,
          ),
        ],
      ),
    );
  }

  Widget _buildCategory(String label, bool isSelected, int index) {
    return GestureDetector(
      onTap: () => controller.changeCategoryIndex(index),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF003D5B).withOpacity(0.3)
              : Colors.transparent,
          border: isSelected
              ? Border.all(color: AppColors.primary, width: 2)
              : null,
          borderRadius: BorderRadius.circular(30.r),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.unselectedTab,
            fontSize: 16.sp,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
