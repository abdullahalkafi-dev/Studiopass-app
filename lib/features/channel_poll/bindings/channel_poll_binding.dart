import 'package:get/get.dart';
import '../controllers/channel_poll_controller.dart';

class ChannelPollBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ChannelPollController>(() => ChannelPollController());
  }
}
