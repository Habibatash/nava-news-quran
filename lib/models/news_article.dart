class NewsArticle {
  const NewsArticle({
    required this.id, required this.title, required this.body,
    this.summary, this.categoryName, this.categorySlug, this.coverImageUrl,
    this.videoUrl, this.isBreaking = false, this.isFeatured = false,
    this.viewCount = 0, this.publishedAt,
  });

  final int id;
  final String title;
  final String body;
  final String? summary;
  final String? categoryName;
  final String? categorySlug;
  final String? coverImageUrl;
  final String? videoUrl;
  final bool isBreaking;
  final bool isFeatured;
  final int viewCount;
  final DateTime? publishedAt;

  factory NewsArticle.fromMap(Map<String, dynamic> map, {required String languageCode}) {
    final categoryValue = map['categories'];
    final category = categoryValue is Map<String, dynamic> ? categoryValue : null;
    String localized(String field) {
      final localizedField = switch (languageCode) {
        'fa' => '${field}_fa', 'en' => '${field}_en', 'ar' => '${field}_ar', _ => field,
      };
      final translated = map[localizedField];
      if (translated is String && translated.trim().isNotEmpty) return translated;
      final fallback = map[field];
      return fallback is String ? fallback : '';
    }
    String? localizedCategory() {
      if (category == null) return null;
      final key = switch (languageCode) {
        'fa' => 'name_fa', 'en' => 'name_en', 'ar' => 'name_ar', _ => 'name_ps',
      };
      final value = category[key] ?? category['name_ps'];
      return value is String && value.trim().isNotEmpty ? value : null;
    }
    final published = map['published_at'];
    return NewsArticle(
      id: (map['id'] as num?)?.toInt() ?? 0,
      title: localized('title'),
      summary: _nullable(localized('summary')),
      body: localized('body'),
      categoryName: localizedCategory(),
      categorySlug: category?['slug'] as String?,
      coverImageUrl: map['cover_image_url'] as String?,
      videoUrl: map['video_url'] as String?,
      isBreaking: map['is_breaking'] == true,
      isFeatured: map['is_featured'] == true,
      viewCount: (map['view_count'] as num?)?.toInt() ?? 0,
      publishedAt: published is String ? DateTime.tryParse(published) : null,
    );
  }
  static String? _nullable(String value) => value.trim().isEmpty ? null : value;
}
