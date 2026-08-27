import 'package:get/get.dart';
import '../controllers/call_controller.dart';

class CallBinding extends Bindings {
  @override
  void dependencies() {
    // CallController is registered as singleton in main.dart
    // This binding just ensures it's available (no-op if already registered)
    Get.find<CallController>();
  }
}
