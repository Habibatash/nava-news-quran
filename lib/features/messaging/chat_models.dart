class ChatRequest {
  const ChatRequest({
    required this.id,
    required this.senderId,
    required this.senderUsername,
    required this.senderDisplayName,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final String senderUsername;
  final String senderDisplayName;
  final DateTime? createdAt;

  factory ChatRequest.fromMap(Map<String, dynamic> row) => ChatRequest(
        id: row['request_id'] as String? ?? '',
        senderId: row['sender_id'] as String? ?? '',
        senderUsername: row['sender_username'] as String? ?? '',
        senderDisplayName: row['sender_display_name'] as String? ?? '',
        createdAt: row['created_at'] is String
            ? DateTime.tryParse(row['created_at'] as String)
            : null,
      );
}

class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.peerUserId,
    required this.peerUsername,
    required this.peerDisplayName,
    this.lastMessage,
    this.lastMessageAt,
  });

  final String id;
  final String peerUserId;
  final String peerUsername;
  final String peerDisplayName;
  final String? lastMessage;
  final DateTime? lastMessageAt;

  factory ChatConversation.fromMap(Map<String, dynamic> row) =>
      ChatConversation(
        id: row['conversation_id'] as String? ?? '',
        peerUserId: row['peer_user_id'] as String? ?? '',
        peerUsername: row['peer_username'] as String? ?? '',
        peerDisplayName: row['peer_display_name'] as String? ??
            row['peer_username'] as String? ??
            '',
        lastMessage: row['last_message'] as String?,
        lastMessageAt: row['last_message_at'] is String
            ? DateTime.tryParse(row['last_message_at'] as String)
            : null,
      );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.kind,
    required this.createdAt,
    this.body,
    this.audioPath,
    this.durationSeconds,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String kind;
  final String? body;
  final String? audioPath;
  final int? durationSeconds;
  final DateTime? createdAt;

  factory ChatMessage.fromMap(Map<String, dynamic> row) => ChatMessage(
        id: row['id']?.toString() ?? '',
        conversationId: row['conversation_id'] as String? ?? '',
        senderId: row['sender_id'] as String? ?? '',
        kind: row['kind'] as String? ?? 'text',
        body: row['body'] as String?,
        audioPath: row['audio_path'] as String?,
        durationSeconds: (row['duration_seconds'] as num?)?.toInt(),
        createdAt: row['created_at'] is String
            ? DateTime.tryParse(row['created_at'] as String)
            : null,
      );
}
