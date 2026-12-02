import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../l10n/admin_strings.dart';
import '../l10n/nava_strings.dart';
import '../models/news_article.dart';
import '../models/news_category.dart';
import '../services/news_repository.dart';
import '../widgets/app_logo.dart';
import '../widgets/cached_news_image.dart';
import '../widgets/empty_state.dart';
import 'admin_screen.dart';
import 'article_detail_screen.dart';
import 'category_feed_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final NewsRepository _repository = NewsRepository();
  late Future<List<NewsArticle>> _feed;
  late Future<List<NewsArticle>> _mostRead;
  String? _activeLanguage;

  @override
  void initState() {
    super.initState();
    _feed = _loadFeed('ps');
    _mostRead = _repository.fetchMostReadArticles(languageCode: 'ps');
  }

  Future<List<NewsArticle>> _loadFeed(String languageCode) =>
      _repository.fetchArticles(languageCode: languageCode, limit: 30);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (_activeLanguage != language) {
      _activeLanguage = language;
      _feed = _loadFeed(language);
      _mostRead = _repository.fetchMostReadArticles(languageCode: language);
    }
  }

  Future<void> _refresh() async {
    final language = _activeLanguage ?? 'ps';
    setState(() {
      _feed = _loadFeed(language);
      _mostRead = _repository.fetchMostReadArticles(languageCode: language);
    });
    try {
      await Future.wait([_feed, _mostRead]);
    } catch (_) {
      // Cached results remain available when the network is unavailable.
    }
  }

  void _openArticle(NewsArticle article) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArticleDetailScreen(article: article),
      ),
    );
  }

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SearchScreen()),
    );
  }

  Widget _buildRail({
    required String title,
    required List<NewsArticle> articles,
  }) {
    if (articles.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(title: title, count: articles.length),
          const SizedBox(height: 10),
          SizedBox(
            height: 258,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.only(end: 2),
              itemCount: articles.length,
              separatorBuilder: (_, __) => const SizedBox(width: 11),
              itemBuilder: (context, index) => SizedBox(
                width: 278,
                child: _HomeArticleTile(
                  article: articles[index],
                  onTap: () => _openArticle(articles[index]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeed() {
    final strings = NavaStrings.of(context);
    return FutureBuilder<List<NewsArticle>>(
      future: _feed,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError && !snapshot.hasData) {
          return Padding(
            padding: const EdgeInsets.only(top: 24),
            child: EmptyState(
              icon: Icons.cloud_off_outlined,
              title: strings.get('connection_error'),
              message: strings.errorMessage(snapshot.error!),
              actionLabel: strings.get('retry'),
              onAction: _refresh,
            ),
          );
        }

        final articles = snapshot.data ?? const <NewsArticle>[];
        if (articles.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 24),
            child: EmptyState(
              icon: Icons.newspaper_outlined,
              title: strings.get('no_news'),
              message: strings.get('no_news'),
              actionLabel: strings.get('refresh'),
              onAction: _refresh,
            ),
          );
        }

        final breaking = articles.where((item) => item.isBreaking).toList();
        final featured = articles.where((item) => item.isFeatured).toList();
        final videos = articles
            .where((item) => item.videoUrl?.trim().isNotEmpty == true)
            .toList();
        final categoryRails = <Widget>[];
        for (final category in NewsCategory.defaults) {
          final related = articles
              .where((item) => item.categorySlug == category.slug)
              .toList();
          if (related.isNotEmpty) {
            categoryRails.add(
              _buildRail(
                title: category.localizedName(_activeLanguage ?? 'ps'),
                articles: related,
              ),
            );
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (breaking.isNotEmpty)
              _buildRail(title: strings.get('breaking'), articles: breaking),
            if (featured.isNotEmpty)
              _buildRail(title: strings.get('featured'), articles: featured),
            if (videos.isNotEmpty)
              _buildRail(title: strings.get('video'), articles: videos),
            ...categoryRails,
            _buildRail(title: strings.get('latest'), articles: articles),
          ],
        );
      },
    );
  }

  Widget _buildMostRead() {
    final strings = NavaStrings.of(context);
    return FutureBuilder<List<NewsArticle>>(
      future: _mostRead,
      builder: (context, snapshot) {
        final articles = snapshot.data ?? const <NewsArticle>[];
        if (snapshot.hasError || articles.isEmpty) {
          return const SizedBox.shrink();
        }
        return _buildRail(title: strings.get('most_read'), articles: articles);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Row(
              children: [
                const AppLogo(size: 46, radius: 14),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    'NAVA',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: _openSearch,
                  tooltip: strings.get('search'),
                  icon: const Icon(Icons.search_rounded),
                ),
                const SizedBox(width: 5),
                IconButton.filledTonal(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AdminScreen()),
                  ),
                  tooltip: AdminStrings.of(context).get('admin_panel'),
                  icon: const Icon(Icons.admin_panel_settings_rounded),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _WelcomeBanner(languageCode: _activeLanguage ?? 'ps'),
            const SizedBox(height: 20),
            _SectionTitle(title: strings.get('all_categories')),
            const SizedBox(height: 11),
            _CategoryRail(languageCode: _activeLanguage ?? 'ps'),
            _buildFeed(),
            _buildMostRead(),
          ],
        ),
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({required this.languageCode});

  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final headline = switch (languageCode) {
      'en' => 'News that matters.\nStories with context.',
      'fa' => 'خبرهای مهم،\nروایت‌های روشن.',
      'ar' => 'أخبار تهمك،\nوروايات موثوقة.',
      _ => 'د نړۍ تازه خبرونه،\nله باوري سرچینو سره.',
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppTheme.navy, Color(0xFF283D80), Color(0xFF147D8A)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.blue.withValues(alpha: 0.18),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppTheme.cyan, size: 17),
              const SizedBox(width: 7),
              Text(
                'NAVA',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.white70,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            headline,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (count != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryRail extends StatelessWidget {
  const _CategoryRail({required this.languageCode});

  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final categories = NewsCategory.defaults.take(8).toList();
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          return ActionChip(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CategoryFeedScreen(category: category),
              ),
            ),
            avatar: Icon(_categoryIcon(category.slug), size: 17),
            label: Text(category.localizedName(languageCode)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          );
        },
      ),
    );
  }

  static IconData _categoryIcon(String slug) => switch (slug) {
        'afghanistan' => Icons.flag_outlined,
        'world' => Icons.public,
        'region' => Icons.map_outlined,
        'politics' => Icons.account_balance_outlined,
        'economy' => Icons.trending_up,
        'video' => Icons.play_circle_outline,
        'sports' => Icons.sports_soccer_outlined,
        _ => Icons.category_outlined,
      };
}

class _HomeArticleTile extends StatelessWidget {
  const _HomeArticleTile({required this.article, required this.onTap});

  final NewsArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = NavaStrings.of(context);
    final imageUrl = article.coverImageUrl?.trim();
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 132,
              child: imageUrl == null || imageUrl.isEmpty
                  ? Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [AppTheme.navy, AppTheme.blue],
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.article_outlined,
                        color: Colors.white70,
                        size: 42,
                      ),
                    )
                  : CachedNewsImage(
                      url: imageUrl,
                      width: double.infinity,
                      height: 132,
                      fit: BoxFit.cover,
                      placeholder: Container(
                        color: theme.colorScheme.primaryContainer,
                        alignment: Alignment.center,
                        child: const Icon(Icons.image_outlined, size: 34),
                      ),
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 3,
                      children: [
                        if (article.isBreaking)
                          _ArticleTag(
                            label: strings.get('breaking'),
                            color: theme.colorScheme.errorContainer,
                            textColor: theme.colorScheme.onErrorContainer,
                          ),
                        if (article.videoUrl?.trim().isNotEmpty == true)
                          _ArticleTag(
                            label: strings.get('video'),
                            color: theme.colorScheme.secondaryContainer,
                            textColor: theme.colorScheme.onSecondaryContainer,
                          ),
                        if (article.categoryName != null)
                          _ArticleTag(
                            label: article.categoryName!,
                            color: theme.colorScheme.surfaceContainerHighest,
                            textColor: theme.colorScheme.onSurfaceVariant,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Text(
                        article.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          height: 1.35,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        if (article.publishedAt != null)
                          Expanded(
                            child: Text(
                              _formatDate(article.publishedAt!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        if (article.viewCount > 0) ...[
                          const Icon(Icons.visibility_outlined, size: 13),
                          const SizedBox(width: 3),
                          Text(
                            '${article.viewCount}',
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime value) {
    final local = value.toLocal();
    return '${local.year.toString().padLeft(4, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.day.toString().padLeft(2, '0')}';
  }
}

class _ArticleTag extends StatelessWidget {
  const _ArticleTag({
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
