import 'package:flutter/material.dart';

import '../app/app_config.dart';
import '../l10n/nava_strings.dart';
import '../models/news_article.dart';
import '../services/news_repository.dart';
import '../widgets/empty_state.dart';
import '../widgets/news_article_card.dart';
import 'article_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final NewsRepository _repository = NewsRepository();
  final TextEditingController _searchController = TextEditingController();
  Future<List<NewsArticle>>? _results;
  String _lastQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search() {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    setState(() {
      _lastQuery = query;
      _results = _repository.fetchArticles(
        languageCode: Localizations.localeOf(context).languageCode,
        searchTerm: query,
        limit: 40,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.get('search'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: strings.get('search_hint'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: _searchController.clear,
                  tooltip: strings.get('search'),
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ),
          Expanded(
            child: !AppConfig.supabaseInitialized
                ? EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: strings.get('backend_title'),
                    message: strings.get('backend_body'),
                  )
                : _results == null
                    ? EmptyState(
                        icon: Icons.manage_search_outlined,
                        title: strings.get('search'),
                        message: strings.get('search_hint'),
                      )
                    : FutureBuilder<List<NewsArticle>>(
                        future: _results,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (snapshot.hasError) {
                            return EmptyState(
                              icon: Icons.error_outline,
                              title: strings.get('connection_error'),
                              message: NavaStrings.of(context).errorMessage(snapshot.error!),
                            );
                          }
                          final results = snapshot.data ?? const <NewsArticle>[];
                          if (results.isEmpty) {
                            return EmptyState(
                              icon: Icons.search_off_rounded,
                              title: strings.get('no_search_results'),
                              message: _lastQuery,
                            );
                          }
                          return ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                            itemCount: results.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final article = results[index];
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
        ],
      ),
    );
  }
}
