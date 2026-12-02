import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/app_config.dart';
import '../l10n/nava_strings.dart';
import '../models/news_article.dart';
import '../services/news_repository.dart';
import '../services/social_repository.dart';
import '../widgets/article_video_player.dart';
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
  final FocusNode _commentFocus = FocusNode();

  late Future<List<ArticleComment>> _comments;
  bool _liked = false;
  int _likeCount = 0;
  int _viewCount = 0;
  bool _socialLoading = true;
  bool _sendingComment = false;

  @override
  void initState() {
    super.initState();
    _comments = _social.fetchComments(widget.article.id).timeout(const Duration(seconds: 8));
    _viewCount = widget.article.viewCount;
    _loadLikes();
    unawaited(_recordArticleView());
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  Future<void> _recordArticleView() async {
    try {
      final count = await _news.recordArticleView(widget.article.id).timeout(const Duration(seconds: 6));
      if (mounted && count != null) setState(() => _viewCount = count);
    } catch (_) {
      // View tracking must never stop a reader from opening a story.
    }
  }

  Future<void> _loadLikes() async {
    try {
      final state = await _social.loadLikeState(widget.article.id).timeout(const Duration(seconds: 6));
      if (!mounted) return;
      setState(() {
        _liked = state.liked;
        _likeCount = state.count;
        _socialLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _socialLoading = false);
    }
  }

  Future<void> _toggleLike() async {
    if (!AppConfig.supabaseInitialized || SupabaseAuth.currentUser == null) {
      _message(NavaStrings.of(context).get('login_to_interact'));
      return;
    }
    if (_socialLoading) return;
    setState(() => _socialLoading = true);
    try {
      final liked = await _social.toggleLike(widget.article.id).timeout(const Duration(seconds: 8));
      if (mounted) {
        setState(() {
          _liked = liked;
          _likeCount = (_likeCount + (liked ? 1 : -1)).clamp(0, 1 << 31).toInt();
        });
      }
    } catch (_) {
      if (mounted) _message(NavaStrings.of(context).get('social_error'));
    } finally {
      if (mounted) setState(() => _socialLoading = false);
    }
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
      await _social.submitComment(widget.article.id, text).timeout(const Duration(seconds: 8));
      _commentController.clear();
      _commentFocus.unfocus();
      if (mounted) _message(NavaStrings.of(context).get('comment_pending'));
    } catch (_) {
      if (mounted) _message(NavaStrings.of(context).get('social_error'));
    } finally {
      if (mounted) setState(() => _sendingComment = false);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _share() async {
    final article = widget.article;
    final text = '${article.title}\n\n${article.summary ?? article.body}\n\nNAVA';
    await SharePlus.instance.share(
      ShareParams(text: text, subject: article.title),
    );
  }

  Future<void> _copyArticle() async {
    final article = widget.article;
    await Clipboard.setData(
      ClipboardData(text: '${article.title}\n\n${article.body}'),
    );
    if (mounted) _message(NavaStrings.of(context).get('copy'));
  }

  Future<void> _openVideoExternally() async {
    final uri = Uri.tryParse(widget.article.videoUrl ?? '');
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      _message(NavaStrings.of(context).get('connection_error'));
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _message(NavaStrings.of(context).get('connection_error'));
    }
  }

  String _formatDate(DateTime value) {
    final local = value.toLocal();
    return '${local.year.toString().padLeft(4, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildEngagementCard(BuildContext context) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          children: [
            FutureBuilder<List<ArticleComment>>(
              future: _comments,
              builder: (context, snapshot) {
                final count = snapshot.data?.length ?? 0;
                return Row(
                  children: [
                    if (_likeCount > 0) ...[
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.thumb_up_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$_likeCount',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (count > 0)
                      Text(
                        '$count ${strings.get('comments')}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                );
              },
            ),
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: _SocialActionButton(
                    icon: _liked ? Icons.thumb_up_rounded : Icons.thumb_up_alt_outlined,
                    label: strings.get(_liked ? 'liked' : 'like'),
                    active: _liked,
                    onTap: _socialLoading ? null : _toggleLike,
                  ),
                ),
                Expanded(
                  child: _SocialActionButton(
                    icon: Icons.mode_comment_outlined,
                    label: strings.get('comments'),
                    onTap: () => _commentFocus.requestFocus(),
                  ),
                ),
                Expanded(
                  child: _SocialActionButton(
                    icon: Icons.share_outlined,
                    label: strings.get('share'),
                    onTap: _share,
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    Icons.person_rounded,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    focusNode: _commentFocus,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 2000,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: strings.get('write_comment'),
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest,
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  onPressed: _sendingComment ? null : _sendComment,
                  tooltip: strings.get('send_comment'),
                  icon: _sendingComment
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                strings.get('comment_moderation_note'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComments(BuildContext context) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);
    return FutureBuilder<List<ArticleComment>>(
      future: _comments,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(18),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              strings.get('social_error'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          );
        }
        final comments = snapshot.data ?? const <ArticleComment>[];
        if (comments.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: Text(
                strings.get('no_comments'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        }
        return Column(
          children: [
            for (final comment in comments)
              _CommentBubble(
                comment: comment,
                timeLabel: comment.createdAt == null
                    ? ''
                    : _formatDate(comment.createdAt!),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);
    final article = widget.article;
    final cover = article.coverImageUrl?.trim();
    final video = article.videoUrl?.trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(article.categoryName ?? strings.get('latest')),
        actions: [
          IconButton(
            tooltip: strings.get('share_story'),
            onPressed: _share,
            icon: const Icon(Icons.share_outlined),
          ),
          IconButton(
            tooltip: strings.get('copy_action'),
            onPressed: _copyArticle,
            icon: const Icon(Icons.copy_all_outlined),
          ),
        ],
      ),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 34),
          children: [
            if (cover != null && cover.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: CachedNewsImage(
                    url: cover,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: Container(
                      color: theme.colorScheme.primaryContainer,
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image_outlined, size: 48),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            if (article.categoryName != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Chip(
                  label: Text(article.categoryName!),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  labelStyle: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            Text(
              article.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (article.publishedAt != null)
                  Text(
                    _formatDate(article.publishedAt!),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (_viewCount > 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.visibility_outlined,
                        size: 15,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$_viewCount ${strings.get('views')}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            if (article.summary != null) ...[
              const SizedBox(height: 16),
              Text(
                article.summary!,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.65,
                ),
              ),
            ],
            if (video != null && video.isNotEmpty) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(Icons.play_circle_outline_rounded),
                  const SizedBox(width: 7),
                  Text(
                    strings.get('video'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ArticleVideoPlayer(
                url: video,
                onOpenExternal: _openVideoExternally,
              ),
            ],
            const SizedBox(height: 20),
            Text(
              article.body,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.9),
            ),
            const SizedBox(height: 24),
            const Divider(),
            Text(
              strings.get('reader_interaction'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            _buildEngagementCard(context),
            const SizedBox(height: 22),
            Text(
              strings.get('comments'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            _buildComments(context),
          ],
        ),
      ),
    );
  }
}

class _SocialActionButton extends StatelessWidget {
  const _SocialActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = active
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentBubble extends StatelessWidget {
  const _CommentBubble({
    required this.comment,
    required this.timeLabel,
  });

  final ArticleComment comment;
  final String timeLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = NavaStrings.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: theme.colorScheme.secondaryContainer,
            child: Icon(
              Icons.person_rounded,
              size: 19,
              color: theme.colorScheme.onSecondaryContainer,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(13, 10, 13, 11),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.get('reader'),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (timeLabel.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      timeLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 7),
                  Text(
                    comment.body,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ],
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
