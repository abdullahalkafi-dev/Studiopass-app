import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studiopass/core/models/message_model.dart';

void main() {
  setUpAll(() => dotenv.testLoad(fileInput: 'MINIO_URL=https://media.studiopass.africa/studiopass'));

  group('MessageModel voice note waveform', () {
    test('reads the recorded bars, keeping them between 0 and 1', () {
      final m = MessageModel.fromJson({
        '_id': 'a1',
        'station': 's1',
        'senderType': 'user',
        'audioUrl': 'voice/a.m4a',
        'audioDuration': 7,
        'waveform': [0.1, 0.5, 1, 1.4, -0.2, '0.3'],
      });
      expect(m.waveform, [0.1, 0.5, 1.0, 1.0, 0.0, 0.3]);
      expect(m.audioDuration, 7);
    });

    test('older notes without bars have none', () {
      final m = MessageModel.fromJson({'_id': 'a2', 'station': 's1', 'audioUrl': 'voice/b.m4a'});
      expect(m.waveform, isNull);
      final empty = MessageModel.fromJson({'_id': 'a3', 'station': 's1', 'waveform': []});
      expect(empty.waveform, isNull);
    });

    test('copyWith keeps the local recording and the bars', () {
      final pending = MessageModel(
        id: 't',
        conversationId: 's1',
        senderId: 'user',
        timestamp: DateTime(2026),
        isSentByMe: true,
        localAudioPath: '/tmp/vn.m4a',
        waveform: const [0.2, 0.4],
      );
      final sent = pending.copyWith(isUploading: false);
      expect(sent.localAudioPath, '/tmp/vn.m4a');
      expect(sent.waveform, [0.2, 0.4]);
    });
  });
}
