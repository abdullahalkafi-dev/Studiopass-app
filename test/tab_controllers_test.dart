import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/features/call/controllers/call_history_controller.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/features/main/bindings/main_binding.dart';
import 'package:studiopass/features/status/controllers/status_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A status reply, a call or the wallet page can be the first to use a tab's controller. GetX removes it
  // together with that page; the tab must still be able to create it.
  test('tab controllers can be created again after a page on top removed them', () async {
    SharedPreferences.setMockInitialValues({});
    await SharedPrefs.init();
    dotenv.testLoad(fileInput: 'BASE_URL=http://127.0.0.1:1');
    MainBinding().dependencies();
    Get.delete<ChatController>();
    Get.delete<StatusController>();
    Get.delete<CallHistoryController>();
    expect(Get.isRegistered<ChatController>(), isTrue);
    expect(Get.isRegistered<StatusController>(), isTrue);
    expect(Get.isRegistered<CallHistoryController>(), isTrue);
    Get.reset();
  });
}
