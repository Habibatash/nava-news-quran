import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path_provider/path_provider.dart';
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

  Future<File> _cacheFile(String key) async {
    final support = await getApplicationSupportDirectory();
    final directory = Directory('${support.path}/nava_news_cache');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return File('${directory.path}/${_stableHash(key)}.json');
  }

  static String _stableHash(String value) {
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(value)) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  Future<List<Map<String, dynamic>>?> _readCachedRows(String key) async {
    try {
      final file = await _cacheFile(key);
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map || decoded['rows'] is! List) return null;
      final rows = decoded['rows'] as List;
      return rows
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList(growable: false);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCachedRows(
    String key,
    List<Map<String, dynamic>> rows,
  ) async {
    try {
      final file = await _cacheFile(key);
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(
        jsonEncode({
          'version': 1,
          'saved_at': DateTime.now().toUtc().toIso8601String(),
          'rows': rows,
        }),
        flush: true,
      );
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
    } catch (_) {
      // Local cache is an enhancement; a storage error must not block news.
    }
  }

  Future<List<NewsCategory>> fetchCategories() async {
    const cacheKey = 'categories:v1';
    try {
      if (!isReady) {
        final cached = await _readCachedRows(cacheKey);
        return cached?.map(NewsCategory.fromMap).toList(growable: false) ??
            NewsCategory.defaults;
      }
      final response = await Supabase.instance.client
          .from('categories')
          .select('id,slug,name_ps,name_fa,name_en,name_ar')
          .eq('is_active', true)
          .order('sort_order')
          .timeout(const Duration(seconds: 8));
      final rows = response.map((row) => Map<String, dynamic>.from(row)).toList();
      await _writeCachedRows(cacheKey, rows);
      return rows.map(NewsCategory.fromMap).toList(growable: false);
    } catch (_) {
      final cached = await _readCachedRows(cacheKey);
      if (cached != null) {
        return cached.map(NewsCategory.fromMap).toList(growable: false);
      }
      rethrow;
    }
  }

  Future<List<NewsArticle>> fetchArticles({
    required String languageCode,
    int? categoryId,
    String? categorySlug,
    String? searchTerm,
    bool breakingOnly = false,
    int limit = 20,
  }) async {
    final search = searchTerm?.trim();
    final cacheKey = [
      'articles:v1',
      languageCode,
      categoryId ?? '',
      categorySlug ?? '',
      search ?? '',
      breakingOnly ? 'breaking' : 'all',
      limit,
    ].join('|');

    List<NewsArticle> parse(List<Map<String, dynamic>> rows) => rows
        .map((row) => NewsArticle.fromMap(row, languageCode: languageCode))
        .toList(growable: false);

    if (!isReady) {
      final cached = await _readCachedRows(cacheKey);
      return cached == null ? const [] : parse(cached);
    }

    try {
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
      if (breakingOnly) query = query.eq('is_breaking', true);
      if (search != null && search.isNotEmpty) {
        query = query.ilike('title', '%${_escapeLike(search)}%');
      }
      final response = await query
          .order('published_at', ascending: false)
          .limit(limit)
          .timeout(const Duration(seconds: 8));
      final rows = response.map((row) => Map<String, dynamic>.from(row)).toList();
      await _writeCachedRows(cacheKey, rows);
      return parse(rows);
    } catch (_) {
      final cached = await _readCachedRows(cacheKey);
      if (cached != null) return parse(cached);
      rethrow;
    }
  }

  Future<List<NewsArticle>> fetchMostReadArticles({
    required String languageCode,
    int limit = 5,
  }) async {
    final cacheKey = 'most_read:v1:$languageCode:$limit';
    List<NewsArticle> parse(List<Map<String, dynamic>> rows) => rows
        .map((row) => NewsArticle.fromMap(row, languageCode: languageCode))
        .toList(growable: false);

    if (!isReady) {
      final cached = await _readCachedRows(cacheKey);
      return cached == null ? const [] : parse(cached);
    }

    try {
      final response = await Supabase.instance.client
          .from('articles')
          .select(_articleColumns)
          .eq('status', 'published')
          .gt('view_count', 0)
          .order('view_count', ascending: false)
          .order('published_at', ascending: false)
          .limit(limit)
          .timeout(const Duration(seconds: 8));
      final rows = response.map((row) => Map<String, dynamic>.from(row)).toList();
      await _writeCachedRows(cacheKey, rows);
      return parse(rows);
    } catch (_) {
      final cached = await _readCachedRows(cacheKey);
      if (cached != null) return parse(cached);
      rethrow;
    }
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
      'p_article_id': articleId,
      'p_viewer_key': viewerKey,
    });
    return (result as num?)?.toInt();
  }

  static bool _looksLikeUuid(String value) =>
      RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-4[0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$')
          .hasMatch(value);

  static String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0F) | 0x40;
    bytes[8] = (bytes[8] & 0x3F) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  static String _escapeLike(String value) =>
      value.replaceAll('%', r'\%').replaceAll('_', r'\_');
}
