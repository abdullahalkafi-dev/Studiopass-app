import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studiopass/core/models/message_model.dart';
import 'package:studiopass/core/models/status_model.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/features/chat/widgets/chat_bubble.dart';
import 'package:studiopass/features/chat/widgets/status_quote_strip.dart';
import 'package:studiopass/features/home/screens/widgets/home_categories.dart';
import 'package:studiopass/features/status/controllers/status_controller.dart';
import 'package:studiopass/features/status/widgets/status_reply_bar.dart';
import 'package:studiopass/features/status/widgets/status_sheets.dart';

StationWithStatuses station(String id) => StationWithStatuses(
      station: StationInfo(id: id, name: 'Station $id'),
      statuses: [
        StatusModel(
          id: 'status-$id',
          stationId: id,
          type: 'manual',
          content: 'Hello',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
          createdAt: DateTime.now(),
        ),
      ],
    );

Map<String, dynamic> messageJson([Map<String, dynamic> extra = const {}]) => {
      'id': 'm1',
      'stationId': 's1',
      'senderType': 'user',
      'content': 'Count me in!',
      'createdAt': '2026-12-24T10:00:00.000Z',
      ...extra,
    };

const quoteJson = {'statusId': 'st1', 'text': 'Win tickets', 'thumbnail': null, 'mediaType': 'text'};

Widget host(Widget child) => ScreenUtilInit(
      designSize: const Size(400, 850),
      child: MaterialApp(home: Scaffold(body: Center(child: child))),
    );

void main() {
  /// Requests the app made, and what the local stand-in server answers next
  late HttpServer server;
  final requests = <({String method, String path, Map<String, dynamic> body})>[];
  late (int, Map<String, dynamic>) Function(String method, String path) answer;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await SharedPrefs.init();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      final raw = await utf8.decoder.bind(r).join();
      requests.add((method: r.method, path: r.uri.path, body: raw.isEmpty ? {} : jsonDecode(raw) as Map<String, dynamic>));
      final (status, body) = answer(r.method, r.uri.path);
      r.response.statusCode = status;
      r.response.headers.contentType = ContentType.json;
      r.response.write(jsonEncode(body));
      await r.response.close();
    });
    dotenv.testLoad(fileInput: 'BASE_URL=http://127.0.0.1:${server.port}');
  });
  tearDownAll(() => server.close(force: true));
  setUp(() {
    // The widget test binding answers every request with 400; these tests use the local stand-in server
    HttpOverrides.global = null;
    requests.clear();
    answer = (_, _) => (200, {'success': true, 'data': {}});
  });

  group('muted stations', () {
    test('the viewer passes over them in both directions', () {
      final c = StatusController();
      c.stationStatuses.value = [station('a'), station('b'), station('c')];
      c.mutedStations.value = [MutedStation(station('b').station)];
      c.selectedStationIndex.value = 0;
      expect(c.nextStatus(), isTrue);
      expect(c.currentStation?.station.id, 'c');
      expect(c.nextStatus(), isFalse);
      c.previousStatus();
      expect(c.currentStation?.station.id, 'a');
      expect(c.hasVisibleStations, isTrue);
    });

    test('mute is sent once and shown at once', () async {
      final c = StatusController();
      expect(await c.setStationMuted(station('a').station, true), isNull);
      expect(c.isStationMuted('a'), isTrue);
      expect(requests.single.method, 'PUT');
      expect(requests.single.path, '/status/mutes/a');
    });

    test('a refused mute is undone and explained', () async {
      answer = (_, _) => (500, {'success': false, 'message': 'Server busy'});
      final c = StatusController();
      expect(await c.setStationMuted(station('a').station, true), 'Server busy');
      expect(c.isStationMuted('a'), isFalse);
    });
  });

  group('status reply', () {
    Future<StatusReplyOutcome> send(ChatController c) => c.sendStatusReply(
          stationId: 's1',
          statusId: 'st1',
          text: 'Count me in!',
          clientMessageId: 'client-id-1',
        );

    test('is a normal message with the status id; the balance follows the server', () async {
      answer = (_, _) => (201, {
            'success': true,
            'data': {'message': messageJson({'replyToStatus': quoteJson}), 'remainingBalance': 4},
          });
      final c = ChatController();
      c.activeStationId.value = 's1';
      expect(await send(c), StatusReplyOutcome.sent);
      expect(requests.single.path, '/message');
      expect(requests.single.body['replyToStatus'], 'st1');
      expect(requests.single.body['clientMessageId'], 'client-id-1');
      expect(c.remainingMessages.value, 4);
      expect(c.messages.single.replyToStatus?.text, 'Win tickets');
      // The same answer again (a retry) does not add a second bubble
      expect(await send(c), StatusReplyOutcome.sent);
      expect(c.messages.length, 1);
    });

    test('refusals are told apart', () async {
      final c = ChatController();
      answer = (_, _) => (400, {'message': 'No active show right now. Please try again during show hours.'});
      expect(await send(c), StatusReplyOutcome.offAir);
      answer = (_, _) => (404, {'message': 'This status is no longer available.', 'code': 'STATUS_UNAVAILABLE'});
      expect(await send(c), StatusReplyOutcome.unavailable);
      answer = (_, _) => (500, {'message': 'Oops'});
      expect(await send(c), StatusReplyOutcome.failed);
      answer = (method, _) => method == 'POST'
          ? (400, {'message': 'Insufficient credits. Top up to send messages.'})
          : (200, {'success': true, 'data': {'balance': 0}});
      expect(await send(c), StatusReplyOutcome.noCredits);
      expect(c.messages, isEmpty);
    });

    test('a server without replies (404) hides the box; other errors leave it to the server', () async {
      answer = (_, _) => (404, {'message': 'Not found'});
      expect((await StatusController().loadReplyInfo('s1'))?.canReply, isFalse);
      answer = (_, _) => (500, {'message': 'Oops'});
      expect(await StatusController().loadReplyInfo('s1'), isNull);
    });
  });

  test('messages without, or with a broken, status tag still load', () {
    expect(MessageModel.fromJson(messageJson()).replyToStatus, isNull);
    expect(MessageModel.fromJson(messageJson({'replyToStatus': null})).replyToStatus, isNull);
    expect(MessageModel.fromJson(messageJson({'replyToStatus': 'x'})).replyToStatus, isNull);
    final m = MessageModel.fromJson(messageJson({'replyToStatus': quoteJson}));
    expect(m.copyWith(isEdited: true).replyToStatus?.statusId, 'st1');
  });

  group('notes in the reply box', () {
    test('cost and show', () {
      expect(StatusReplyBar.costNote(null), 'Uses 1 credit');
      expect(StatusReplyBar.costNote(const StatusReplyInfo(canReply: true, showName: 'Morning Drive')),
          'Uses 1 credit · goes to Morning Drive');
    });
    test('next show', () {
      final info = StatusReplyInfo(
        canReply: false,
        isOffAir: true,
        nextShowName: 'Morning Drive',
        nextShowStartsAt: DateTime(2026, 12, 25, 6),
      );
      expect(StatusReplyBar.offAirNote(info, now: DateTime(2026, 12, 24, 20)), 'Next show: Morning Drive, Tomorrow, 6:00 AM');
    });
  });

  Widget bar(StatusReplyInfo info, TextEditingController text, VoidCallback onSend) => host(StatusReplyBar(
        controller: text,
        focusNode: FocusNode(),
        info: info,
        sending: false,
        error: null,
        onSend: onSend,
      ));

  testWidgets('reply box: cost is visible, empty text cannot be sent', (tester) async {
    var sent = 0;
    await tester.pumpWidget(bar(const StatusReplyInfo(canReply: true), TextEditingController(), () => sent++));
    await tester.pump();
    expect(find.text('Uses 1 credit'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Send reply'));
    expect(sent, 0);
    await tester.enterText(find.byType(TextField), 'Hi');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Send reply'));
    expect(sent, 1);
  });

  testWidgets('reply box: off air there is nothing to type in', (tester) async {
    await tester.pumpWidget(bar(const StatusReplyInfo(canReply: false, isOffAir: true), TextEditingController(), () {}));
    await tester.pump();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Off air, replies are closed'), findsOneWidget);
  });

  testWidgets('report form: needs a reason, sends the server value', (tester) async {
    String? reason;
    await tester.pumpWidget(host(StatusReportForm(onSend: (r, note) async {
      reason = r;
      return 'Network is slow. Please try again.';
    })));
    await tester.pump();
    await tester.tap(find.text('Send report'));
    expect(reason, isNull);
    await tester.tap(find.text('False or misleading'));
    await tester.pump();
    await tester.tap(find.text('Send report'));
    await tester.pump();
    expect(reason, 'misleading');
    expect(find.text('Network is slow. Please try again.'), findsOneWidget);
  });

  testWidgets('chat bubble: status strip above a reply, none on other messages', (tester) async {
    await tester.pumpWidget(host(Column(children: [
      ChatBubble(message: MessageModel.fromJson(messageJson({'replyToStatus': quoteJson}))),
      ChatBubble(message: MessageModel.fromJson(messageJson({'content': 'Plain'}))),
    ])));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(StatusQuoteStrip), findsOneWidget);
    expect(find.text('Win tickets'), findsOneWidget);
    expect(find.text('Count me in!'), findsOneWidget);
    // Only a listener's cost note on the status viewer may speak about credits
    expect(find.textContaining('credit'), findsNothing);
  });

  test('home tabs', () => expect(HomeCategories.labels, ['Radio', 'TV', 'Channels', 'Favourites']));
}
