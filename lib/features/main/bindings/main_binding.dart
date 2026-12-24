import 'package:get/get.dart';
import '../controllers/main_controller.dart';
import '../../home/controllers/home_controller.dart';
import '../../profile/controllers/profile_controller.dart';
import '../../chat/controllers/chat_controller.dart';
import '../../call/controllers/call_controller.dart';
import '../../call/controllers/call_history_controller.dart';
import '../../status/controllers/status_controller.dart';
import '../../notification/controllers/notification_controller.dart';
import '../../../core/services/show_service.dart';

class MainBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MainController>(() => MainController());
    Get.lazyPut<HomeController>(() => HomeController());
    Get.lazyPut<ProfileController>(() => ProfileController());
    // fenix: a tab's controller can be used first by a page on top (status reply, call, wallet). Closing that page
    // removes it, so it must be possible to create it again when its tab opens.
    Get.lazyPut<ChatController>(() => ChatController(), fenix: true);
    Get.lazyPut<CallController>(() => CallController());
    Get.lazyPut<CallHistoryController>(() => CallHistoryController(), fenix: true);
    Get.lazyPut<StatusController>(() => StatusController(), fenix: true);
    Get.lazyPut<NotificationController>(() => NotificationController(), fenix: true);
    Get.put<ShowService>(ShowService(), permanent: true);
  }
}
