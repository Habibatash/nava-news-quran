import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/app_config.dart';
import 'chat_models.dart';

class ChatRepository {
  SupabaseClient get _client {
    if (!AppConfig.supabaseInitialized) {
      throw StateError('NAVA backend is not configured.');
    }
    return Supabase.instance.client;
  }

  User? get currentUser => AppConfig.supabaseInitialized
      ? Supabase.instance.client.auth.currentUser
      : null;

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String displayName,
  }) {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
      emailRedirectTo: AppConfig.authRedirectUrl,
      data: {'name': displayName.trim()},
    );
  }


  Future<void> resendSignupConfirmation(String email) async {
    final value = email.trim();
    if (!value.contains('@')) throw ArgumentError('A valid email address is required.');
    await _client.auth.resend(
      type: OtpType.signup,
      email: value,
      emailRedirectTo: AppConfig.authRedirectUrl,
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<Map<String, dynamic>?> loadMyProfile() async {
    final user = currentUser;
    if (user == null) return null;
    return _client
        .from('user_profiles')
        .select('username,display_name,allow_chat_requests')
        .eq('user_id', user.id)
        .maybeSingle();
  }

  Future<void> saveMyProfile({
    required String username,
    required String displayName,
    required bool allowRequests,
  }) async {
    if (currentUser == null) throw StateError('Sign in required.');
    await _client.rpc('set_my_chat_profile', params: {
      'p_username': username.trim().toLowerCase(),
      'p_display_name': displayName.trim(),
      'p_allow_chat_requests': allowRequests,
    });
  }

  Future<void> sendChatRequest(String username) async {
    await _client.rpc(
      'send_chat_request',
      params: {'p_target_username': username.trim().replaceFirst('@', '').toLowerCase()},
    );
  }

  Future<List<ChatRequest>> incomingRequests() async {
    final rows = await _client.rpc('my_incoming_chat_requests');
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map((row) => ChatRequest.fromMap(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Future<void> respondToRequest({
    required String requestId,
    required bool accept,
  }) async {
    await _client.rpc('respond_to_chat_request', params: {
      'p_request_id': requestId,
      'p_accept': accept,
    });
  }

  Future<List<ChatConversation>> conversations() async {
    final rows = await _client.rpc('my_chat_conversations');
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map((row) => ChatConversation.fromMap(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    final controller = StreamController<List<ChatMessage>>();
    final channel = _client.channel(
      'nava-chat:$conversationId',
      opts: const RealtimeChannelConfig(private: true),
    );

    Future<void> refresh() async {
      try {
        final rows = await _client
            .from('chat_messages')
            .select('id,conversation_id,sender_id,kind,body,audio_path,duration_seconds,created_at')
            .eq('conversation_id', conversationId)
            .order('created_at');
        if (!controller.isClosed) {
          controller.add(rows.map(ChatMessage.fromMap).toList(growable: false));
        }
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'chat_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (_) => unawaited(refresh()),
        )
        .subscribe();

    unawaited(refresh());
    controller.onCancel = () async {
      await _client.removeChannel(channel);
    };
    return controller.stream;
  }

  Future<void> sendTextMessage({
    required String conversationId,
    required String body,
  }) async {
    final userId = currentUser?.id;
    final text = body.trim();
    if (userId == null) throw StateError('Sign in required.');
    if (text.isEmpty || text.length > 4000) {
      throw ArgumentError('Message must contain 1 to 4000 characters.');
    }
    await _client.from('chat_messages').insert({
      'conversation_id': conversationId,
      'sender_id': userId,
      'kind': 'text',
      'body': text,
    });
  }

  Future<void> sendVoiceMessage({
    required String conversationId,
    required Uint8List bytes,
    required int durationSeconds,
  }) async {
    final userId = currentUser?.id;
    if (userId == null) throw StateError('Sign in required.');
    if (bytes.isEmpty || bytes.length > 3 * 1024 * 1024) {
      throw ArgumentError('Voice message must be smaller than 3 MB.');
    }
    if (durationSeconds < 1 || durationSeconds > 90) {
      throw ArgumentError('Voice message duration must be between 1 and 90 seconds.');
    }

    final fileName = '${DateTime.now().microsecondsSinceEpoch}.m4a';
    final path = '$conversationId/$userId/$fileName';

    await _client.storage.from('nava-chat-audio').uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(
        contentType: 'audio/mp4',
        cacheControl: '600',
        upsert: false,
      ),
    );

    try {
      await _client.from('chat_messages').insert({
        'conversation_id': conversationId,
        'sender_id': userId,
        'kind': 'voice',
        'audio_path': path,
        'duration_seconds': durationSeconds,
      });
    } catch (_) {
      await _client.storage.from('nava-chat-audio').remove([path]);
      rethrow;
    }
  }

  Future<String> signedVoiceUrl(String path) =>
      _client.storage.from('nava-chat-audio').createSignedUrl(path, 300);

  Future<void> blockUser(String targetUserId) async {
    await _client.rpc('block_chat_user', params: {'p_target_user_id': targetUserId});
  }

  Future<void> reportUser({
    required String targetUserId,
    required String reason,
  }) async {
    final text = reason.trim();
    if (text.length < 8 || text.length > 1000) {
      throw ArgumentError('Please provide 8 to 1000 characters.');
    }
    await _client.rpc('report_chat_user', params: {
      'p_target_user_id': targetUserId,
      'p_reason': text,
    });
  }
}
