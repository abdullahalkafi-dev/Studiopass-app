import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/broadcast_item_card.dart';
import '../controllers/global_search_controller.dart';

class SearchScreen extends GetView<GlobalSearchController> {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: TextField(
          autofocus: true,
          style: TextStyle(color: Colors.white, fontSize: 16.sp),
          onChanged: controller.updateQuery,
          decoration: InputDecoration(
            hintText: 'Search radios, tvs, channels...',
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 16.sp),
            border: InputBorder.none,
          ),
        ),
      ),
      body: Column(
        children: [
          SizedBox(height: 10.h),
          // Category Chips
          _buildCategoryChips(),
          SizedBox(height: 20.h),
          // Results
          Expanded(
            child: Obx(() {
              final results = controller.filteredResults;
              if (results.isEmpty) {
                return _buildEmptyState();
              }
              return ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                itemCount: results.length,
                separatorBuilder: (context, index) => SizedBox(height: 16.h),
                itemBuilder: (context, index) {
                  return BroadcastItemCard(
                    station: results[index],
                    showTypeBadge: true,
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    final categories = ['All', 'Radios', 'TVs', 'Channels'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        children: categories.map((cat) {
          return Obx(() {
            bool isSelected = controller.selectedCategory.value == cat;
            return Padding(
              padding: EdgeInsets.only(right: 10.w),
              child: ChoiceChip(
                label: Text(cat),
                selected: isSelected,
                onSelected: (selected) {
                  if (selected) controller.updateCategory(cat);
                },
                backgroundColor: Colors.white.withOpacity(0.1),
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.white70,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.r),
                ),
                showCheckmark: false,
              ),
            );
          });
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64.sp,
            color: Colors.white.withOpacity(0.2),
          ),
          SizedBox(height: 16.h),
          Text(
            controller.searchQuery.value.isEmpty
                ? 'Type something to search'
                : 'No results found',
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 16.sp,
            ),
          ),
        ],
      ),
    );
  }
}
