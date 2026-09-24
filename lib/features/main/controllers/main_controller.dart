import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/services/deep_link_router.dart';
import 'package:studiopass/core/utils/profile_gate.dart';
import '../../call/controllers/call_history_controller.dart';

class MainController extends GetxController {
  var selectedIndex = 0.obs;

  @override
  void onReady() {
    super.onReady();
    // Hard gate: never allow Main/Home while name or image is missing
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!ProfileGate.isComplete()) {
        ProfileGate.enforce();
        return;
      }
      DeepLinkRouter.consumePending();
    });
  }

  void changeTabIndex(int index) {
    selectedIndex.value = index;
    if (index == 3) {
      if (Get.isRegistered<CallHistoryController>()) {
        Get.find<CallHistoryController>().ensureLoaded(refresh: false);
      }
    }
  }
}
