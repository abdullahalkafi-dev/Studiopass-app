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
    Get.lazyPut<ChatController>(() => ChatController());
    Get.lazyPut<CallController>(() => CallController());
    Get.lazyPut<CallHistoryController>(() => CallHistoryController());
    Get.lazyPut<StatusController>(() => StatusController());
    Get.lazyPut<NotificationController>(() => NotificationController(), fenix: true);
    Get.put<ShowService>(ShowService(), permanent: true);
  }
}
