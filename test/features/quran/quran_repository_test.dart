import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nava_news_quran/models/quran_models.dart';
import 'package:nava_news_quran/services/quran_repository.dart';

void main() {
  const surah = QuranSurah(
    number: 1,
    arabicName: 'سُورَةُ ٱلْفَاتِحَةِ',
    englishName: 'Al-Faatiha',
    englishMeaning: 'The Opening',
    numberOfAyahs: 1,
    revelationType: 'Meccan',
  );

  Map<String, dynamic> apiResponse(Map<String, dynamic> data) => {
        'code': 200,
        'status': 'OK',
        'data': data,
      };

  test('joins matching Uthmani text and verified audio', () async {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/quran-uthmani')) {
        return http.Response(
          jsonEncode(apiResponse({
            'number': 1,
            'ayahs': [
              {'number': 1, 'numberInSurah': 1, 'text': '  نَصٌّ عَرَبِيٌّ\n'}
            ],
            'edition': {'identifier': 'quran-uthmani'},
          })),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode(apiResponse({
          'number': 1,
          'ayahs': [
            {
              'number': 1,
              'numberInSurah': 1,
              'audio': 'https://cdn.islamic.network/quran/audio/128/ar.alafasy/1.mp3',
            }
          ],
          'edition': {'identifier': 'ar.alafasy'},
        })),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final repository = QuranRepository(client: client);

    final result = await repository.fetchSurah(surah);

    expect(result.ayahs, hasLength(1));
    expect(result.ayahs.first.text, '  نَصٌّ عَرَبِيٌّ\n');
    expect(result.ayahs.first.audioUrl.host, 'cdn.islamic.network');
    expect(result.textEdition, 'quran-uthmani');
    expect(result.audioEdition, 'ar.alafasy');
    expect(result.reciterName, 'مشاري العفاسي');
    repository.close();
  });

  test('rejects a verse-count mismatch', () async {
    final client = MockClient((request) async {
      final isText = request.url.path.endsWith('/quran-uthmani');
      return http.Response(
        jsonEncode(apiResponse({
          'number': 1,
          'ayahs': isText
              ? [
                  {'number': 1, 'numberInSurah': 1, 'text': 'نص'},
                  {'number': 2, 'numberInSurah': 2, 'text': 'نص'},
                ]
              : [
                  {
                    'number': 1,
                    'numberInSurah': 1,
                    'audio': 'https://cdn.islamic.network/quran/audio/128/ar.alafasy/1.mp3',
                  }
                ],
          'edition': {
            'identifier': isText ? 'quran-uthmani' : 'ar.alafasy',
          },
        })),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final repository = QuranRepository(client: client);

    await expectLater(
      repository.fetchSurah(surah),
      throwsA(isA<QuranApiException>()),
    );
    repository.close();
  });

  test('rejects an invalid surah identifier', () {
    expect(
      () => QuranSurah.fromJson({
        'number': 0,
        'name': 'name',
        'englishName': 'name',
        'englishNameTranslation': 'meaning',
        'numberOfAyahs': 1,
        'revelationType': 'Meccan',
      }),
      throwsFormatException,
    );
  });

  test('preserves the exact Arabic text string', () {
    const original = '  عَرَبِيٌّ مُشَكَّلٌ\n';
    final ayah = QuranAyah.fromJson(
      textJson: {
        'number': 1,
        'numberInSurah': 1,
        'text': original,
      },
      audioJson: {
        'number': 1,
        'numberInSurah': 1,
        'audio': 'https://cdn.islamic.network/quran/audio/128/ar.alafasy/1.mp3',
      },
    );

    expect(ayah.text, original);
  });
}
