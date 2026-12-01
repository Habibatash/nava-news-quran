import 'package:flutter_test/flutter_test.dart';
import 'package:nava_news_quran/features/messaging/chat_models.dart';

void main() {
  group('ChatMessage', () {
    test('parses a text message', () {
      final message = ChatMessage.fromMap({
        'id': 'msg-1',
        'conversation_id': 'conv-1',
        'sender_id': 'user-1',
        'kind': 'text',
        'body': 'سلام',
        'created_at': '2026-12-01T12:00:00Z',
      });

      expect(message.id, 'msg-1');
      expect(message.conversationId, 'conv-1');
      expect(message.senderId, 'user-1');
      expect(message.kind, 'text');
      expect(message.body, 'سلام');
      expect(message.audioPath, isNull);
    });

    test('parses a voice message without exposing a public URL', () {
      final message = ChatMessage.fromMap({
        'id': 'msg-2',
        'conversation_id': 'conv-2',
        'sender_id': 'user-2',
        'kind': 'voice',
        'audio_path': 'conv-2/user-2/voice.m4a',
        'duration_seconds': 42,
        'created_at': '2026-12-01T12:01:00Z',
      });

      expect(message.kind, 'voice');
      expect(message.audioPath, 'conv-2/user-2/voice.m4a');
      expect(message.durationSeconds, 42);
      expect(message.body, isNull);
    });
  });

  group('ChatRequest', () {
    test('parses a private contact request', () {
      final request = ChatRequest.fromMap({
        'request_id': 'request-1',
        'sender_id': 'user-1',
        'sender_username': 'nava_reader',
        'sender_display_name': 'NAVA Reader',
        'created_at': '2026-12-01T12:00:00Z',
      });

      expect(request.id, 'request-1');
      expect(request.senderUsername, 'nava_reader');
      expect(request.senderDisplayName, 'NAVA Reader');
    });
  });
}
