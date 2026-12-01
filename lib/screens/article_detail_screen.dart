import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/nava_strings.dart';
import '../models/news_article.dart';

class ArticleDetailScreen extends StatelessWidget {
  const ArticleDetailScreen({super.key, required this.article});

  final NewsArticle article;

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(article.categoryName ?? strings.get('latest')),
        actions: [
          IconButton(
            tooltip: strings.get('copy_action'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: '${article.title}\n\n${article.body}'));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(strings.get('copy'))),
                );
              }
            },
            icon: const Icon(Icons.copy_all_outlined),
          ),
        ],
      ),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
          children: [
            if (article.coverImageUrl != null && article.coverImageUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    article.coverImageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: theme.colorScheme.primaryContainer,
                      child: const Icon(Icons.broken_image_outlined, size: 48),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 18),
            if (article.categoryName != null)
              Text(
                article.categoryName!,
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            const SizedBox(height: 8),
            Text(
              article.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
                height: 1.4,
              ),
            ),
            if (article.publishedAt != null) ...[
              const SizedBox(height: 10),
              Text(
                article.publishedAt!.toLocal().toString().split('.').first,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (article.summary != null) ...[
              const SizedBox(height: 16),
              Text(
                article.summary!,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.6,
                ),
              ),
            ],
            const SizedBox(height: 18),
            if (article.videoUrl != null && article.videoUrl!.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 18),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.play_circle_outline),
                    const SizedBox(width: 10),
                    Expanded(child: Text(strings.get('video'))),
                    FilledButton.tonal(
                      onPressed: () async {
                        final uri = Uri.tryParse(article.videoUrl!);
                        if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(strings.get('connection_error'))),
                            );
                          }
                          return;
                        }
                        final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
                        if (!opened && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(strings.get('connection_error'))),
                          );
                        }
                      },
                      child: Text(strings.get('open_video')),
                    ),
                  ],
                ),
              ),
            Text(
              article.body,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.85),
            ),
          ],
        ),
      ),
    );
  }
}
