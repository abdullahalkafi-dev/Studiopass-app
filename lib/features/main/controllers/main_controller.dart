import 'package:get/get.dart';
import '../../call/controllers/call_history_controller.dart';

class MainController extends GetxController {
  var selectedIndex = 0.obs;

  void changeTabIndex(int index) {
    selectedIndex.value = index;
    if (index == 3) {
      if (Get.isRegistered<CallHistoryController>()) {
        Get.find<CallHistoryController>().fetchCalls(refresh: true);
      }
    }
  }
}
