import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/widgets/pill_tabs.dart';
import '../../controllers/home_controller.dart';

/// Home category tabs. VA1: client pill strip; names stay ours (D3).
class HomeCategories extends GetView<HomeController> {
  const HomeCategories({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => PillTabs(
        labels: const ['Radios', 'TVs', 'Channels', 'Followed'],
        selected: controller.selectedCategoryIndex.value,
        onChanged: controller.changeCategoryIndex,
        pageController: controller.pageController,
      ),
    );
  }
}
