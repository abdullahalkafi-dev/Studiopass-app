import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studiopass/core/models/status_model.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/features/status/controllers/status_controller.dart';
import 'package:studiopass/features/status/screens/status_viewer_screen.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await SharedPrefs.init();
    dotenv.testLoad(fileInput: 'BASE_URL=http://127.0.0.1:1');
  });

  testWidgets('one tap on the reply box keeps it focused with the keyboard open', (tester) async {
    final c = Get.put(StatusController());
    addTearDown(Get.reset);
    c.stationStatuses.value = [
      StationWithStatuses(
        station: StationInfo(id: 'a', name: 'Station A'),
        statuses: [
          StatusModel(
            id: 'status-a',
            stationId: 'a',
            type: 'manual',
            content: 'Hello',
            expiresAt: DateTime.now().add(const Duration(hours: 1)),
            createdAt: DateTime.now(),
          ),
        ],
      ),
    ];
    c.selectedStationIndex.value = 0;
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(400, 850),
      child: const GetMaterialApp(home: StatusViewerScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 100));

    final before = tester.state(find.byType(EditableText));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // The same field, not a rebuilt one: a rebuilt field loses the keyboard
    expect(identical(tester.state(find.byType(EditableText)), before), isTrue);
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
