class NewsCategory {
  const NewsCategory({
    required this.slug,
    required this.namePs,
    this.nameFa,
    this.nameEn,
    this.nameAr,
    this.id,
  });

  final int? id;
  final String slug;
  final String namePs;
  final String? nameFa;
  final String? nameEn;
  final String? nameAr;

  String localizedName(String languageCode) {
    switch (languageCode) {
      case 'fa':
        return _nonEmpty(nameFa, namePs);
      case 'en':
        return _nonEmpty(nameEn, namePs);
      case 'ar':
        return _nonEmpty(nameAr, namePs);
      default:
        return namePs;
    }
  }

  static String _nonEmpty(String? value, String fallback) =>
      value == null || value.trim().isEmpty ? fallback : value;

  factory NewsCategory.fromMap(Map<String, dynamic> map) {
    return NewsCategory(
      id: (map['id'] as num?)?.toInt(),
      slug: (map['slug'] as String?) ?? '',
      namePs: (map['name_ps'] as String?) ?? '',
      nameFa: map['name_fa'] as String?,
      nameEn: map['name_en'] as String?,
      nameAr: map['name_ar'] as String?,
    );
  }

  static const defaults = <NewsCategory>[
    NewsCategory(slug: 'afghanistan', namePs: 'افغانستان', nameFa: 'افغانستان', nameEn: 'Afghanistan', nameAr: 'أفغانستان'),
    NewsCategory(slug: 'world', namePs: 'نړۍ', nameFa: 'جهان', nameEn: 'World', nameAr: 'العالم'),
    NewsCategory(slug: 'region', namePs: 'سیمه', nameFa: 'منطقه', nameEn: 'Region', nameAr: 'المنطقة'),
    NewsCategory(slug: 'politics', namePs: 'سیاست', nameFa: 'سیاست', nameEn: 'Politics', nameAr: 'السياسة'),
    NewsCategory(slug: 'economy', namePs: 'اقتصاد', nameFa: 'اقتصاد', nameEn: 'Economy', nameAr: 'الاقتصاد'),
    NewsCategory(slug: 'video', namePs: 'ویډیو', nameFa: 'ویدیو', nameEn: 'Video', nameAr: 'فيديو'),
    NewsCategory(slug: 'sports', namePs: 'ورزش', nameFa: 'ورزش', nameEn: 'Sports', nameAr: 'رياضة'),
    NewsCategory(slug: 'technology', namePs: 'ټکنالوژي', nameFa: 'فناوری', nameEn: 'Technology', nameAr: 'التقنية'),
    NewsCategory(slug: 'culture', namePs: 'کلتور', nameFa: 'فرهنگ', nameEn: 'Culture', nameAr: 'الثقافة'),
    NewsCategory(slug: 'reports', namePs: 'راپورونه', nameFa: 'گزارش‌ها', nameEn: 'Reports', nameAr: 'تقارير'),
    NewsCategory(slug: 'photos', namePs: 'انځورونه', nameFa: 'تصاویر', nameEn: 'Photos', nameAr: 'صور'),
    NewsCategory(slug: 'health', namePs: 'روغتیا', nameFa: 'سلامت', nameEn: 'Health', nameAr: 'الصحة'),
    NewsCategory(slug: 'analysis', namePs: 'شننې', nameFa: 'تحلیل', nameEn: 'Analysis', nameAr: 'تحليلات'),
  ];
}
