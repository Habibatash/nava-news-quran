import 'package:flutter_test/flutter_test.dart';
import 'package:nava_news_quran/models/news_article.dart';

void main() {
  group('NewsArticle.fromMap', () {
    final row = <String, dynamic>{
      'id': 41,
      'title': 'اصلي سرلیک',
      'title_fa': 'عنوان فارسی',
      'title_en': 'English headline',
      'title_ar': 'عنوان عربي',
      'summary': 'لنډیز',
      'summary_fa': 'خلاصه',
      'summary_en': 'Summary',
      'summary_ar': 'ملخص',
      'body': 'د خبر متن',
      'body_fa': 'متن خبر',
      'body_en': 'Article body',
      'body_ar': 'نص الخبر',
      'cover_image_url': 'https://example.invalid/news.webp',
      'video_url': null,
      'is_breaking': true,
      'is_featured': false,
      'view_count': 287,
      'published_at': '2026-11-30T10:00:00Z',
      'categories': <String, dynamic>{
        'name_ps': 'افغانستان',
        'name_fa': 'افغانستان',
        'name_en': 'Afghanistan',
        'name_ar': 'أفغانستان',
        'slug': 'afghanistan',
      },
    };

    test('selects requested language fields', () {
      final article = NewsArticle.fromMap(row, languageCode: 'en');
      expect(article.id, 41);
      expect(article.title, 'English headline');
      expect(article.body, 'Article body');
      expect(article.categoryName, 'Afghanistan');
      expect(article.isBreaking, isTrue);
      expect(article.viewCount, 287);
    });

    test('falls back to Pashto when translation is missing', () {
      final data = Map<String, dynamic>.from(row)..remove('title_fa');
      final article = NewsArticle.fromMap(data, languageCode: 'fa');
      expect(article.title, 'اصلي سرلیک');
      expect(article.body, 'متن خبر');
    });

    test('defaults view count to zero for older article rows', () {
      final data = Map<String, dynamic>.from(row)..remove('view_count');
      final article = NewsArticle.fromMap(data, languageCode: 'ps');
      expect(article.viewCount, 0);
    });

    test('parses published date and optional fields', () {
      final article = NewsArticle.fromMap(row, languageCode: 'ps');
      expect(article.publishedAt, isNotNull);
      expect(article.coverImageUrl, 'https://example.invalid/news.webp');
      expect(article.videoUrl, isNull);
      expect(article.viewCount, 287);
    });
  });
}
