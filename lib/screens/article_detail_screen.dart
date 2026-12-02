import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/app_config.dart';
import '../l10n/nava_strings.dart';
import '../models/news_article.dart';
import '../services/social_repository.dart';
import '../services/news_repository.dart';
import '../widgets/cached_news_image.dart';

class ArticleDetailScreen extends StatefulWidget {
  const ArticleDetailScreen({super.key, required this.article});
  final NewsArticle article;

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  final SocialRepository _social = SocialRepository();
  final NewsRepository _news = NewsRepository();
  final TextEditingController _commentController = TextEditingController();
  late Future<List<ArticleComment>> _comments;
  bool _liked = false;
  int _likeCount = 0;
  int _viewCount = 0;
  bool _socialLoading = true;
  bool _sendingComment = false;

  @override
  void initState() {
    super.initState();
    _comments = _social.fetchComments(widget.article.id);
    _viewCount = widget.article.viewCount;
    _loadLikes();
    unawaited(_recordArticleView());
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _recordArticleView() async {
    try {
      final count = await _news.recordArticleView(widget.article.id);
      if (mounted && count != null) setState(() => _viewCount = count);
    } catch (_) {
      // View tracking must never stop a reader from opening a story.
    }
  }

  Future<void> _loadLikes() async {
    try {
      final state = await _social.loadLikeState(widget.article.id);
      if (!mounted) return;
      setState(() { _liked = state.liked; _likeCount = state.count; _socialLoading = false; });
    } catch (_) {
      if (mounted) setState(() => _socialLoading = false);
    }
  }

  Future<void> _toggleLike() async {
    if (!AppConfig.supabaseInitialized || SupabaseAuth.currentUser == null) {
      _message(NavaStrings.of(context).get('login_to_interact'));
      return;
    }
    try {
      final liked = await _social.toggleLike(widget.article.id);
      if (mounted) setState(() { _liked = liked; _likeCount += liked ? 1 : -1; });
    } catch (_) { _message(NavaStrings.of(context).get('social_error')); }
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (!AppConfig.supabaseInitialized || SupabaseAuth.currentUser == null) {
      _message(NavaStrings.of(context).get('login_to_interact'));
      return;
    }
    if (text.isEmpty || _sendingComment) return;
    setState(() => _sendingComment = true);
    try {
      await _social.submitComment(widget.article.id, text);
      _commentController.clear();
      if (mounted) _message(NavaStrings.of(context).get('comment_pending'));
    } catch (_) { if (mounted) _message(NavaStrings.of(context).get('social_error')); }
    if (mounted) setState(() => _sendingComment = false);
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _share() async {
    final text = '${widget.article.title}\\n\\n${widget.article.summary ?? widget.article.body}\\n\\nNAVA';
    await SharePlus.instance.share(ShareParams(text: text, subject: widget.article.title));
  }

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);
    final article = widget.article;
    return Scaffold(
      appBar: AppBar(
        title: Text(article.categoryName ?? strings.get('latest')),
        actions: [
          IconButton(tooltip: strings.get('share_story'), onPressed: _share, icon: const Icon(Icons.share_outlined)),
          IconButton(tooltip: strings.get('copy_action'), onPressed: () async {
            await Clipboard.setData(ClipboardData(text: '${article.title}\\n\\n${article.body}'));
            if (context.mounted) _message(strings.get('copy'));
          }, icon: const Icon(Icons.copy_all_outlined)),
        ],
      ),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
          children: [
            if (article.coverImageUrl != null && article.coverImageUrl!.isNotEmpty)
              ClipRRect(borderRadius: BorderRadius.circular(20), child: AspectRatio(
                aspectRatio: 16 / 9,
                child: CachedNewsImage(
                  url: article.coverImageUrl!,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: Container(
                    color: theme.colorScheme.primaryContainer,
                    alignment: Alignment.center,
                    child: const Icon(Icons.broken_image_outlined, size: 48),
                  ),
                ),
              )),
            const SizedBox(height: 18),
            if (article.categoryName != null) Text(article.categoryName!,
              style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(article.title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, height: 1.4)),
            if (article.publishedAt != null) ...[
              const SizedBox(height: 10),
              Text(article.publishedAt!.toLocal().toString().split('.').first,
                style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
            if (_viewCount > 0) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.visibility_outlined, size: 16, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 5),
                  Text('$_viewCount ${strings.get('views')}',
                    style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ],
            if (article.summary != null) ...[
              const SizedBox(height: 16),
              Text(article.summary!, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.6)),
            ],
            const SizedBox(height: 18),
            if (article.videoUrl != null && article.videoUrl!.isNotEmpty)
              Container(margin: const EdgeInsets.only(bottom: 18), padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: theme.colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  const Icon(Icons.play_circle_outline), const SizedBox(width: 10),
                  Expanded(child: Text(strings.get('video'))),
                  FilledButton.tonal(onPressed: () async {
                    final uri = Uri.tryParse(article.videoUrl!);
                    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) { _message(strings.get('connection_error')); return; }
                    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
                    if (!opened && context.mounted) _message(strings.get('connection_error'));
                  }, child: Text(strings.get('open_video'))),
                ])),
            Text(article.body, style: theme.textTheme.bodyLarge?.copyWith(height: 1.85)),
            const SizedBox(height: 22),
            const Divider(),
            Wrap(spacing: 10, runSpacing: 8, children: [
              OutlinedButton.icon(onPressed: _socialLoading ? null : _toggleLike,
                icon: Icon(_liked ? Icons.thumb_up : Icons.thumb_up_outlined),
                label: Text('${_liked ? strings.get('liked') : strings.get('like')} · $_likeCount')),
              OutlinedButton.icon(onPressed: _share, icon: const Icon(Icons.share_outlined), label: Text(strings.get('share'))),
            ]),
            const SizedBox(height: 18),
            Text(strings.get('comments'), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            TextField(controller: _commentController, minLines: 2, maxLines: 5, maxLength: 2000,
              decoration: InputDecoration(hintText: strings.get('write_comment'), border: const OutlineInputBorder())),
            Align(alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.icon(onPressed: _sendingComment ? null : _sendComment,
                icon: const Icon(Icons.send_outlined), label: Text(strings.get('send_comment')))),
            const SizedBox(height: 14),
            FutureBuilder<List<ArticleComment>>(
              future: _comments,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: Padding(
                  padding: EdgeInsets.all(18), child: CircularProgressIndicator()));
                final comments = snapshot.data ?? const <ArticleComment>[];
                if (comments.isEmpty) return Padding(padding: const EdgeInsets.all(12),
                  child: Text(strings.get('no_comments'), textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant)));
                return Column(children: comments.map((comment) => Card(
                  child: ListTile(leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                    title: Text(strings.get('reader')), subtitle: Text(comment.body),
                    isThreeLine: comment.body.length > 70),
                )).toList());
              },
            ),
          ],
        ),
      ),
    );
  }
}

class SupabaseAuth {
  static dynamic get currentUser {
    if (!AppConfig.supabaseInitialized) return null;
    return Supabase.instance.client.auth.currentUser;
  }
}
