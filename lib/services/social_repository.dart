import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/app_config.dart';

class ArticleComment {
  const ArticleComment({required this.body, required this.createdAt});
  final String body;
  final DateTime? createdAt;

  factory ArticleComment.fromMap(Map<String, dynamic> row) => ArticleComment(
    body: row['body'] as String? ?? '',
    createdAt: row['created_at'] is String ? DateTime.tryParse(row['created_at'] as String) : null,
  );
}

class SocialRepository {
  bool get isReady => AppConfig.supabaseInitialized;
  SupabaseClient get _client => Supabase.instance.client;
  String? get _userId => _client.auth.currentUser?.id;

  Future<({bool liked, int count})> loadLikeState(int articleId) async {
    if (!isReady) return (liked: false, count: 0);
    final rows = await _client.from('article_likes').select('id').eq('article_id', articleId);
    final userId = _userId;
    var liked = false;
    if (userId != null) {
      final own = await _client.from('article_likes').select('id')
          .eq('article_id', articleId).eq('user_id', userId).maybeSingle();
      liked = own != null;
    }
    return (liked: liked, count: rows.length);
  }

  Future<bool> toggleLike(int articleId) async {
    final userId = _userId;
    if (!isReady || userId == null) throw StateError('Sign in required');
    final existing = await _client.from('article_likes').select('id')
        .eq('article_id', articleId).eq('user_id', userId).maybeSingle();
    if (existing != null) {
      await _client.from('article_likes').delete().eq('id', existing['id']);
      return false;
    }
    await _client.from('article_likes').insert({'article_id': articleId, 'user_id': userId});
    return true;
  }

  Future<List<ArticleComment>> fetchComments(int articleId) async {
    if (!isReady) return const [];
    final rows = await _client.from('article_comments').select('body,created_at')
        .eq('article_id', articleId).eq('status', 'published')
        .order('created_at', ascending: false).limit(50);
    return rows.map(ArticleComment.fromMap).toList(growable: false);
  }

  Future<void> submitComment(int articleId, String body) async {
    final userId = _userId;
    final text = body.trim();
    if (!isReady || userId == null) throw StateError('Sign in required');
    if (text.isEmpty || text.length > 2000) throw ArgumentError('Invalid comment');
    await _client.from('article_comments').insert({
      'article_id': articleId, 'user_id': userId, 'body': text, 'status': 'pending',
    });
  }
}
