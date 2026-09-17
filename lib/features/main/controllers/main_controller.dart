import 'package:get/get.dart';
import 'package:studiopass/core/services/deep_link_router.dart';
import '../../call/controllers/call_history_controller.dart';

class MainController extends GetxController {
  var selectedIndex = 0.obs;

  @override
  void onReady() {
    super.onReady();
    // Open any deep link that arrived before the main shell was ready
    DeepLinkRouter.consumePending();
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
