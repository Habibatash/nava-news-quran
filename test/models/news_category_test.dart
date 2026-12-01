import 'package:flutter_test/flutter_test.dart';
import 'package:nava_news_quran/models/news_category.dart';

void main() {
  group('NewsCategory', () {
    test('localizes category names', () {
      const category = NewsCategory(
        slug: 'world',
        namePs: 'نړۍ',
        nameFa: 'جهان',
        nameEn: 'World',
        nameAr: 'العالم',
      );

      expect(category.localizedName('ps'), 'نړۍ');
      expect(category.localizedName('fa'), 'جهان');
      expect(category.localizedName('en'), 'World');
      expect(category.localizedName('ar'), 'العالم');
    });

    test('uses Pashto fallback if a translation is empty', () {
      const category = NewsCategory(
        slug: 'afghanistan',
        namePs: 'افغانستان',
        nameEn: ' ',
      );
      expect(category.localizedName('en'), 'افغانستان');
    });

    test('parses category records from Supabase rows', () {
      final category = NewsCategory.fromMap({
        'id': 8,
        'slug': 'technology',
        'name_ps': 'ټکنالوژي',
        'name_en': 'Technology',
      });
      expect(category.id, 8);
      expect(category.slug, 'technology');
      expect(category.localizedName('en'), 'Technology');
    });
  });
}
