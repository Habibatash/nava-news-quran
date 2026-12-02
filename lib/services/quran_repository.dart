import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/quran_models.dart';

class QuranApiException implements Exception {
  const QuranApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Bundled Tanzil Uthmani text: all 114 surahs and 6,236 ayahs work offline.
/// Audio URLs are still streamed separately when the reader chooses playback.
class QuranRepository {
  static const String textEdition = 'Tanzil Uthmani';
  static const String audioEdition = 'ar.alafasy';
  static const String reciterName = 'مشاري العفاسي';

  static Future<List<QuranSurah>>? _surahsFuture;
  static Future<Map<String, dynamic>>? _textFuture;

  Future<List<QuranSurah>> fetchSurahs() =>
      _surahsFuture ??= _loadSurahs();

  Future<List<QuranSurah>> _loadSurahs() async {
    try {
      final raw = jsonDecode(
        await rootBundle.loadString('assets/quran/chapters.json'),
      );
      if (raw is! Map || raw['chapters'] is! List) {
        throw const QuranApiException('Bundled Quran chapter metadata is invalid.');
      }
      final chapters = raw['chapters'] as List;
      if (chapters.length != 114) {
        throw const QuranApiException('The bundled Quran index must contain 114 surahs.');
      }

      final surahs = <QuranSurah>[];
      for (var index = 0; index < chapters.length; index++) {
        final row = chapters[index];
        if (row is! Map) {
          throw const QuranApiException('A Quran chapter record is incomplete.');
        }
        final type = row['type'] == 'meccan' ? 'Meccan' :
            row['type'] == 'medinan' ? 'Medinan' : null;
        surahs.add(QuranSurah.fromJson({
          'number': row['id'],
          'name': row['name'],
          'englishName': row['transliteration'],
          'englishNameTranslation': row['translation'],
          'numberOfAyahs': row['total_verses'],
          'revelationType': type,
        }));
        if (surahs.last.number != index + 1) {
          throw const QuranApiException('The bundled surah order is invalid.');
        }
      }
      return List.unmodifiable(surahs);
    } on QuranApiException {
      rethrow;
    } catch (_) {
      throw const QuranApiException('Could not read the offline Quran index.');
    }
  }

  Future<Map<String, dynamic>> _loadFullText() async {
    try {
      final raw = jsonDecode(
        await rootBundle.loadString('assets/quran/uthmani.json'),
      );
      if (raw is! Map || raw.length != 114) {
        throw const QuranApiException('The bundled Arabic Quran text is incomplete.');
      }
      var totalAyahs = 0;
      for (var surah = 1; surah <= 114; surah++) {
        final rows = raw['$surah'];
        if (rows is! List || rows.isEmpty) {
          throw QuranApiException('The bundled text for surah $surah is missing.');
        }
        for (var index = 0; index < rows.length; index++) {
          final row = rows[index];
          if (row is! Map ||
              row['chapter'] != surah ||
              row['verse'] != index + 1 ||
              row['text'] is! String ||
              (row['text'] as String).isEmpty) {
            throw QuranApiException('The bundled text for $surah:${index + 1} is invalid.');
          }
        }
        totalAyahs += rows.length;
      }
      if (totalAyahs != 6236) {
        throw const QuranApiException('The bundled Quran must contain exactly 6,236 ayahs.');
      }
      return Map<String, dynamic>.from(raw);
    } on QuranApiException {
      rethrow;
    } catch (_) {
      throw const QuranApiException('Could not read the offline Arabic Quran text.');
    }
  }

  Future<QuranSurahContent> fetchSurah(QuranSurah surah) async {
    if (surah.number < 1 || surah.number > 114) {
      throw const QuranApiException('Invalid surah number.');
    }
    final fullText = await (_textFuture ??= _loadFullText());
    final rows = fullText['${surah.number}'];
    if (rows is! List || rows.length != surah.numberOfAyahs) {
      throw QuranApiException(
        'Offline verse count for ${surah.englishName} did not match chapter metadata.',
      );
    }

    final allSurahs = await fetchSurahs();
    var firstGlobalNumber = 1;
    for (final chapter in allSurahs) {
      if (chapter.number == surah.number) break;
      firstGlobalNumber += chapter.numberOfAyahs;
    }

    final ayahs = <QuranAyah>[];
    for (var index = 0; index < rows.length; index++) {
      final row = rows[index];
      if (row is! Map ||
          row['chapter'] != surah.number ||
          row['verse'] != index + 1 ||
          row['text'] is! String) {
        throw QuranApiException('Invalid offline ayah ${surah.number}:${index + 1}.');
      }
      final globalNumber = firstGlobalNumber + index;
      ayahs.add(QuranAyah(
        globalNumber: globalNumber,
        numberInSurah: index + 1,
        text: row['text'] as String,
        audioUrl: Uri.https(
          'cdn.islamic.network',
          '/quran/audio/128/ar.alafasy/$globalNumber.mp3',
        ),
      ));
    }

    return QuranSurahContent(
      surah: surah,
      ayahs: List.unmodifiable(ayahs),
      textEdition: textEdition,
      audioEdition: audioEdition,
      reciterName: reciterName,
    );
  }

  /// Kept for existing screen lifecycle compatibility; bundled assets need no client disposal.
  void close() {}
}
