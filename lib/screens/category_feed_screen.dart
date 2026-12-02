import 'package:flutter/material.dart';

import '../app/app_config.dart';
import '../l10n/nava_strings.dart';
import '../models/news_article.dart';
import '../models/news_category.dart';
import '../services/news_repository.dart';
import '../widgets/empty_state.dart';
import '../widgets/news_article_card.dart';
import 'article_detail_screen.dart';

class CategoryFeedScreen extends StatefulWidget {
  const CategoryFeedScreen({super.key, required this.category});

  final NewsCategory category;

  @override
  State<CategoryFeedScreen> createState() => _CategoryFeedScreenState();
}

class _CategoryFeedScreenState extends State<CategoryFeedScreen> {
  final NewsRepository _repository = NewsRepository();
  late Future<List<NewsArticle>> _articles;

  String? _activeLanguage;

  @override
  void initState() {
    super.initState();
    _articles = Future.value(const <NewsArticle>[]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (_activeLanguage != language) {
      _activeLanguage = language;
      _articles = _load(language);
    }
  }

  Future<List<NewsArticle>> _load(String languageCode) => _repository.fetchArticles(
        languageCode: languageCode,
        categoryId: widget.category.id,
        categorySlug: widget.category.slug,
        limit: 50,
      );

  Future<void> _refresh() async {
    setState(() => _articles = _load(_activeLanguage ?? 'ps'));
    try {
      await _articles;
    } catch (_) {
      // The screen renders the connection error state.
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final title = widget.category.localizedName(Localizations.localeOf(context).languageCode);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: !AppConfig.supabaseInitialized
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 70),
                  EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: strings.get('backend_title'),
                    message: strings.get('backend_body'),
                  ),
                ],
              )
            : FutureBuilder<List<NewsArticle>>(
                future: _articles,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 60),
                        EmptyState(
                          icon: Icons.cloud_off_outlined,
                          title: strings.get('connection_error'),
                          message: NavaStrings.of(context).errorMessage(snapshot.error!),
                          actionLabel: strings.get('retry'),
                          onAction: _refresh,
                        ),
                      ],
                    );
                  }
                  final articles = snapshot.data ?? const <NewsArticle>[];
                  if (articles.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 60),
                        EmptyState(
                          icon: Icons.newspaper_outlined,
                          title: strings.get('no_news'),
                          message: strings.get('category_empty'),
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: articles.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final article = articles[index];
                      return NewsArticleCard(
                        article: article,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ArticleDetailScreen(article: article),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
