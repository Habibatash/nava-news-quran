import 'package:flutter/material.dart';

import '../app/app_config.dart';
import '../app/app_theme.dart';
import '../l10n/nava_strings.dart';
import '../models/news_article.dart';
import '../models/news_category.dart';
import '../services/news_repository.dart';
import '../widgets/app_logo.dart';
import '../widgets/empty_state.dart';
import '../widgets/news_article_card.dart';
import 'article_detail_screen.dart';
import 'category_feed_screen.dart';
import 'search_screen.dart';
import 'admin_screen.dart';
import '../l10n/admin_strings.dart';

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
      _repository.fetchArticles(languageCode: languageCode, limit: 18);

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
      // Each section renders its own connection/error state.
    }
  }

  String _backendConnectionMessage(NavaStrings strings) {
    final issue = AppConfig.supabaseStartupIssue;
    if (issue == null) return strings.get('backend_body');
    if (issue.startsWith('backend_init_failed:')) {
      final errorType = issue.substring('backend_init_failed:'.length);
      return '${strings.get('backend_init_failed')} ($errorType)';
    }
    return strings.get(issue);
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                const AppLogo(size: 46, radius: 14),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NAVA',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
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
                    MaterialPageRoute<void>(
                      builder: (_) => const AdminScreen(),
                    ),
                  ),
                  tooltip: AdminStrings.of(context).get('admin_panel'),
                  icon: const Icon(Icons.admin_panel_settings_rounded),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _WelcomeBanner(
              languageCode: _activeLanguage ?? 'ps',
              onSearch: _openSearch,
            ),
            const SizedBox(height: 20),
            _SectionTitle(title: strings.get('all_categories')),
            const SizedBox(height: 11),
            _CategoryRail(languageCode: _activeLanguage ?? 'ps'),
            const SizedBox(height: 22),
            _SectionTitle(title: strings.get('latest')),
            const SizedBox(height: 11),
            if (!AppConfig.supabaseInitialized)
              EmptyState(
                icon: Icons.cloud_off_outlined,
                title: strings.get('backend_title'),
                message: _backendConnectionMessage(strings),
              )
            else
              FutureBuilder<List<NewsArticle>>(
                future: _feed,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 44),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return EmptyState(
                      icon: Icons.cloud_off_outlined,
                      title: strings.get('connection_error'),
                      message: NavaStrings.of(context).errorMessage(snapshot.error!),
                      actionLabel: strings.get('retry'),
                      onAction: _refresh,
                    );
                  }
                  final articles = snapshot.data ?? const <NewsArticle>[];
                  if (articles.isEmpty) {
                    return EmptyState(
                      icon: Icons.newspaper_outlined,
                      title: strings.get('no_news'),
                      message: strings.get('no_news'),
                      actionLabel: strings.get('refresh'),
                      onAction: _refresh,
                    );
                  }

                  final breaking = articles.where((item) => item.isBreaking).toList();
                  final featured = articles.where((item) => item.isFeatured).toList();
                  final lead = featured.isNotEmpty ? featured.first : articles.first;
                  final remaining = articles.where((item) => item.id != lead.id).toList();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (breaking.isNotEmpty) ...[
                        _BreakingStrip(article: breaking.first, onTap: () => _openArticle(breaking.first)),
                        const SizedBox(height: 14),
                      ],
                      _FeaturedArticleCard(article: lead, onTap: () => _openArticle(lead)),
                      const SizedBox(height: 18),
                      for (final article in remaining)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: NewsArticleCard(
                            article: article,
                            onTap: () => _openArticle(article),
                          ),
                        ),
                    ],
                  );
                },
              ),
            if (AppConfig.supabaseInitialized) ...[
              const SizedBox(height: 24),
              _SectionTitle(title: strings.get('most_read')),
              const SizedBox(height: 10),
              FutureBuilder<List<NewsArticle>>(
                future: _mostRead,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) return const SizedBox.shrink();
                  final mostRead = snapshot.data ?? const <NewsArticle>[];
                  if (mostRead.isEmpty) return const SizedBox.shrink();
                  return Column(
                    children: [
                      for (final article in mostRead)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: NewsArticleCard(article: article, onTap: () => _openArticle(article)),
                        ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({required this.languageCode, required this.onSearch});

  final String languageCode;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final headline = switch (languageCode) {
      'en' => 'News that matters.\nStories with context.',
      'fa' => 'خبرهای مهم،\nروایت‌های روشن.',
      'ar' => 'أخبار تهمك،\nوروايات موثوقة.',
      _ => 'د نړۍ تازه خبرونه،\nله باوري سرچینو سره.',
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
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
          const SizedBox(height: 15),
          OutlinedButton.icon(
            onPressed: onSearch,
            icon: const Icon(Icons.search, size: 18),
            label: Text(strings.get('open_search')),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white54),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
      );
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

class _BreakingStrip extends StatelessWidget {
  const _BreakingStrip({required this.article, required this.onTap});
  final NewsArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.campaign_rounded),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.error,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  strings.get('breaking'),
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  article.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const Icon(Icons.chevron_left),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedArticleCard extends StatelessWidget {
  const _FeaturedArticleCard({required this.article, required this.onTap});
  final NewsArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 190,
              child: article.coverImageUrl == null || article.coverImageUrl!.isEmpty
                  ? Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [AppTheme.navy, AppTheme.blue],
                        ),
                      ),
                      child: const Center(
                        child: Icon(Icons.article_rounded, color: Colors.white70, size: 56),
                      ),
                    )
                  : Image.network(
                      article.coverImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: theme.colorScheme.primaryContainer,
                        child: const Icon(Icons.broken_image_outlined, size: 48),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (article.categoryName != null)
                    Text(
                      article.categoryName!,
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  const SizedBox(height: 7),
                  Text(
                    article.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      height: 1.35,
                    ),
                  ),
                  if (article.summary != null) ...[
                    const SizedBox(height: 7),
                    Text(
                      article.summary!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
