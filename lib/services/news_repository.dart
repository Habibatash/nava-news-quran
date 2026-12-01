import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/app_config.dart';
import '../models/news_article.dart';
import '../models/news_category.dart';

class NewsRepository {
  NewsRepository();

  static const _articleColumns =
      'id,title,title_fa,title_en,title_ar,summary,summary_fa,summary_en,summary_ar,'
      'body,body_fa,body_en,body_ar,category_id,cover_image_url,video_url,'
      'is_breaking,is_featured,published_at,'
      'categories(name_ps,name_fa,name_en,name_ar,slug)';

  static const _articleColumnsWithCategory =
      'id,title,title_fa,title_en,title_ar,summary,summary_fa,summary_en,summary_ar,'
      'body,body_fa,body_en,body_ar,category_id,cover_image_url,video_url,'
      'is_breaking,is_featured,published_at,'
      'categories!inner(name_ps,name_fa,name_en,name_ar,slug)';

  bool get isReady => AppConfig.supabaseInitialized;

  Future<List<NewsCategory>> fetchCategories() async {
    if (!isReady) return NewsCategory.defaults;

    final response = await Supabase.instance.client
        .from('categories')
        .select('id,slug,name_ps,name_fa,name_en,name_ar')
        .eq('is_active', true)
        .order('sort_order');

    return response
        .map((row) => NewsCategory.fromMap(row))
        .toList(growable: false);
  }

  Future<List<NewsArticle>> fetchArticles({
    required String languageCode,
    int? categoryId,
    String? categorySlug,
    String? searchTerm,
    bool breakingOnly = false,
    int limit = 20,
  }) async {
    if (!isReady) return const [];

    final columns = categoryId == null && categorySlug != null
        ? _articleColumnsWithCategory
        : _articleColumns;
    var query = Supabase.instance.client
        .from('articles')
        .select(columns)
        .eq('status', 'published');

    if (categoryId != null) {
      query = query.eq('category_id', categoryId);
    } else if (categorySlug != null) {
      query = query.eq('categories.slug', categorySlug);
    }
    if (breakingOnly) {
      query = query.eq('is_breaking', true);
    }
    final search = searchTerm?.trim();
    if (search != null && search.isNotEmpty) {
      query = query.ilike('title', '%${_escapeLike(search)}%');
    }

    final rows = await query.order('published_at', ascending: false).limit(limit);
    return rows
        .map((row) => NewsArticle.fromMap(row, languageCode: languageCode))
        .toList(growable: false);
  }

  static String _escapeLike(String value) =>
      value.replaceAll('%', r'\%').replaceAll('_', r'\_');
}
