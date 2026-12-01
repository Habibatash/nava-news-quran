import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../app/app_config.dart';
import '../models/news_article.dart';
import '../models/news_category.dart';

class NewsRepository {
  NewsRepository();
  static const _articleColumns =
      'id,title,title_fa,title_en,title_ar,summary,summary_fa,summary_en,summary_ar,'
      'body,body_fa,body_en,body_ar,category_id,cover_image_url,video_url,'
      'is_breaking,is_featured,view_count,published_at,categories(name_ps,name_fa,name_en,name_ar,slug)';
  static const _articleColumnsWithCategory =
      'id,title,title_fa,title_en,title_ar,summary,summary_fa,summary_en,summary_ar,'
      'body,body_fa,body_en,body_ar,category_id,cover_image_url,video_url,'
      'is_breaking,is_featured,view_count,published_at,categories!inner(name_ps,name_fa,name_en,name_ar,slug)';
  bool get isReady => AppConfig.supabaseInitialized;

  Future<List<NewsCategory>> fetchCategories() async {
    if (!isReady) return NewsCategory.defaults;
    final response = await Supabase.instance.client.from('categories')
        .select('id,slug,name_ps,name_fa,name_en,name_ar')
        .eq('is_active', true).order('sort_order');
    return response.map((row) => NewsCategory.fromMap(row)).toList(growable: false);
  }

  Future<List<NewsArticle>> fetchArticles({
    required String languageCode, int? categoryId, String? categorySlug,
    String? searchTerm, bool breakingOnly = false, int limit = 20,
  }) async {
    if (!isReady) return const [];
    final columns = categoryId == null && categorySlug != null ? _articleColumnsWithCategory : _articleColumns;
    var query = Supabase.instance.client.from('articles').select(columns).eq('status', 'published');
    if (categoryId != null) {
      query = query.eq('category_id', categoryId);
    } else if (categorySlug != null) {
      query = query.eq('categories.slug', categorySlug);
    }
    if (breakingOnly) query = query.eq('is_breaking', true);
    final search = searchTerm?.trim();
    if (search != null && search.isNotEmpty) query = query.ilike('title', '%${_escapeLike(search)}%');
    final rows = await query.order('published_at', ascending: false).limit(limit);
    return rows.map((row) => NewsArticle.fromMap(row, languageCode: languageCode)).toList(growable: false);
  }

  Future<List<NewsArticle>> fetchMostReadArticles({required String languageCode, int limit = 5}) async {
    if (!isReady) return const [];
    final rows = await Supabase.instance.client.from('articles').select(_articleColumns)
        .eq('status', 'published').gt('view_count', 0)
        .order('view_count', ascending: false).order('published_at', ascending: false).limit(limit);
    return rows.map((row) => NewsArticle.fromMap(row, languageCode: languageCode)).toList(growable: false);
  }

  Future<int?> recordArticleView(int articleId) async {
    if (!isReady || articleId <= 0) return null;
    final preferences = await SharedPreferences.getInstance();
    var viewerKey = preferences.getString('nava_viewer_key');
    if (viewerKey == null || !_looksLikeUuid(viewerKey)) {
      viewerKey = _newUuid();
      await preferences.setString('nava_viewer_key', viewerKey);
    }
    final result = await Supabase.instance.client.rpc('record_article_view', params: {
      'p_article_id': articleId, 'p_viewer_key': viewerKey,
    });
    return (result as num?)?.toInt();
  }

  static bool _looksLikeUuid(String value) =>
      RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-4[0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$').hasMatch(value);

  static String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0F) | 0x40;
    bytes[8] = (bytes[8] & 0x3F) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }
  static String _escapeLike(String value) => value.replaceAll('%', r'\%').replaceAll('_', r'\_');
}
