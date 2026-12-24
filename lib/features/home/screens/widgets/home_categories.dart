import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/widgets/pill_tabs.dart';
import '../../controllers/home_controller.dart';

/// Home category tabs. VA1: client pill strip; names as the client asked (D3).
class HomeCategories extends GetView<HomeController> {
  const HomeCategories({super.key});

  static const labels = ['Radio', 'TV', 'Channels', 'Favourites'];

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => PillTabs(
        labels: labels,
        selected: controller.selectedCategoryIndex.value,
        onChanged: controller.changeCategoryIndex,
        pageController: controller.pageController,
      ),
    );
  }
}
