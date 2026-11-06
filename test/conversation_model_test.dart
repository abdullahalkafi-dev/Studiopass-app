import 'package:flutter_test/flutter_test.dart';
import 'package:studiopass/core/models/conversation_model.dart';

Map<String, dynamic> json(Map<String, dynamic> extra) => {
      '_id': 's1',
      'stationName': 'Radio Alpha',
      'lastMessage': 'hi',
      'lastMessageTime': '2026-11-07T10:00:00.000Z',
      ...extra,
    };

void main() {
  test('the badge is the station\'s unread replies, not my messages waiting for an answer', () {
    final c = ConversationModel.fromJson(json({'unreadCount': 2, 'waitingCount': 5, 'unrepliedCount': 5}));
    expect(c.unreadCount, 2);
  });

  test('an older server without unreadCount shows no badge (instead of the old "waiting" number)', () {
    final c = ConversationModel.fromJson(json({'unrepliedCount': 4}));
    expect(c.unreadCount, 0);
  });

  test('favourite comes from the followed flag', () {
    expect(ConversationModel.fromJson(json({'isFollowed': true})).isFavourite, isTrue);
    expect(ConversationModel.fromJson(json({})).isFavourite, isFalse);
  });
}
