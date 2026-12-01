import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/quran_models.dart';

class QuranApiException implements Exception {
  const QuranApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class QuranRepository {
  QuranRepository({http.Client? client}) : _client = client ?? http.Client();

  static const String _host = 'api.alquran.cloud';
  static const String textEdition = 'quran-uthmani';
  static const String audioEdition = 'ar.alafasy';
  static const String reciterName = 'مشاري العفاسي';

  final http.Client _client;

  Future<List<QuranSurah>> fetchSurahs() async {
    final json = await _getJson('/v1/surah');
    final data = json['data'];
    if (data is! List || data.length != 114) {
      throw const QuranApiException('The source did not return all 114 surahs.');
    }

    final surahs = data
        .whereType<Map>()
        .map((row) => QuranSurah.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);

    if (surahs.length != 114) {
      throw const QuranApiException('The surah index is incomplete.');
    }
    for (var index = 0; index < surahs.length; index++) {
      if (surahs[index].number != index + 1) {
        throw const QuranApiException('The surah index order is invalid.');
      }
    }
    return surahs;
  }

  Future<QuranSurahContent> fetchSurah(QuranSurah surah) async {
    final results = await Future.wait([
      _getJson('/v1/surah/${surah.number}/$textEdition'),
      _getJson('/v1/surah/${surah.number}/$audioEdition'),
    ]);

    final textData = results[0]['data'];
    final audioData = results[1]['data'];
    if (textData is! Map || audioData is! Map) {
      throw const QuranApiException('The source returned an invalid surah.');
    }

    final textMap = Map<String, dynamic>.from(textData);
    final audioMap = Map<String, dynamic>.from(audioData);
    final textEditionInfo = textMap['edition'];
    final audioEditionInfo = audioMap['edition'];

    if ((textMap['number'] as num?)?.toInt() != surah.number ||
        textEditionInfo is! Map ||
        textEditionInfo['identifier'] != textEdition) {
      throw const QuranApiException('The Arabic text edition could not be verified.');
    }
    if ((audioMap['number'] as num?)?.toInt() != surah.number ||
        audioEditionInfo is! Map ||
        audioEditionInfo['identifier'] != audioEdition) {
      throw const QuranApiException('The audio edition could not be verified.');
    }

    final textAyahs = textMap['ayahs'];
    final audioAyahs = audioMap['ayahs'];
    if (textAyahs is! List ||
        audioAyahs is! List ||
        textAyahs.length != surah.numberOfAyahs ||
        audioAyahs.length != surah.numberOfAyahs ||
        textAyahs.length != audioAyahs.length) {
      throw QuranApiException(
        'Verse count for ${surah.englishName} did not match the surah metadata.',
      );
    }

    final ayahs = <QuranAyah>[];
    for (var index = 0; index < textAyahs.length; index++) {
      final textRow = textAyahs[index];
      final audioRow = audioAyahs[index];
      if (textRow is! Map || audioRow is! Map) {
        throw const QuranApiException('A verse record is incomplete.');
      }
      final ayah = QuranAyah.fromJson(
        textJson: Map<String, dynamic>.from(textRow),
        audioJson: Map<String, dynamic>.from(audioRow),
      );
      if (ayah.numberInSurah != index + 1) {
        throw const QuranApiException('Verse ordering could not be verified.');
      }
      ayahs.add(ayah);
    }

    return QuranSurahContent(
      surah: surah,
      ayahs: List.unmodifiable(ayahs),
      textEdition: textEdition,
      audioEdition: audioEdition,
      reciterName: reciterName,
    );
  }

  Future<Map<String, dynamic>> _getJson(String path) async {
    final uri = Uri.https(_host, path);
    late final http.Response response;
    try {
      response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw const QuranApiException('The Quran source request timed out.');
    } catch (_) {
      throw const QuranApiException('Could not connect to the Quran source.');
    }

    if (response.statusCode != 200) {
      throw QuranApiException('The Quran source returned HTTP ${response.statusCode}.');
    }

    late final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw const QuranApiException('The Quran source returned invalid JSON.');
    }

    if (decoded is! Map ||
        decoded['code'] != 200 ||
        decoded['status'] != 'OK') {
      throw const QuranApiException('The Quran source did not confirm the response.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  void close() => _client.close();
}
