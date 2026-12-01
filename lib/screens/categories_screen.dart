import 'package:flutter/material.dart';

import '../l10n/nava_strings.dart';
import '../models/news_category.dart';
import '../services/news_repository.dart';
import 'category_feed_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final NewsRepository _repository = NewsRepository();
  late Future<List<NewsCategory>> _categories;

  @override
  void initState() {
    super.initState();
    _categories = _repository.fetchCategories();
  }

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(strings.get('all_categories'))),
      body: FutureBuilder<List<NewsCategory>>(
        future: _categories,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final categories = snapshot.data ?? NewsCategory.defaults;
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.48,
            ),
            itemBuilder: (context, index) {
              final category = categories[index];
              final icon = _iconFor(category.slug);
              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CategoryFeedScreen(category: category),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 43,
                          height: 43,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(icon, color: Theme.of(context).colorScheme.primary),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                category.localizedName(language),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            const Icon(Icons.arrow_outward_rounded, size: 16),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  IconData _iconFor(String slug) => switch (slug) {
        'afghanistan' => Icons.flag_outlined,
        'world' => Icons.public,
        'region' => Icons.map_outlined,
        'politics' => Icons.account_balance_outlined,
        'economy' => Icons.trending_up,
        'video' => Icons.play_circle_outline,
        'sports' => Icons.sports_soccer_outlined,
        'technology' => Icons.devices_outlined,
        'culture' => Icons.museum_outlined,
        'reports' => Icons.article_outlined,
        'photos' => Icons.photo_library_outlined,
        'health' => Icons.health_and_safety_outlined,
        _ => Icons.analytics_outlined,
      };
}
