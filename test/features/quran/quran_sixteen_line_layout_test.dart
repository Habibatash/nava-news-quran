import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nava_news_quran/models/quran_models.dart';
import 'package:nava_news_quran/services/quran_sixteen_line_layout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each reading page contains exactly sixteen rows', () {
    const verses = <QuranAyah>[
      QuranAyah(
        globalNumber: 1,
        numberInSurah: 1,
        text: 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
        audioUrl: Uri(scheme: 'https', host: 'cdn.islamic.network', path: '/quran/audio/128/ar.alafasy/1.mp3'),
      ),
      QuranAyah(
        globalNumber: 2,
        numberInSurah: 2,
        text: 'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ',
        audioUrl: Uri(scheme: 'https', host: 'cdn.islamic.network', path: '/quran/audio/128/ar.alafasy/2.mp3'),
      ),
    ];

    final pages = QuranSixteenLineLayout.buildPages(
      ayahs: verses,
      maxWidth: 300,
      textStyle: const TextStyle(fontSize: 18),
    );

    expect(pages, isNotEmpty);
    expect(pages.every((page) => page.length == 16), isTrue);
    final visibleText = pages.expand((page) => page).join(' ');
    expect(visibleText, contains('بِسْمِ'));
    expect(visibleText, contains('ٱلْحَمْدُ'));
    expect(visibleText, contains('۝1'));
    expect(visibleText, contains('۝2'));
  });

  test('long Arabic verse text wraps without losing words', () {
    const phrase = 'ٱلرَّحْمَٰنِ ٱلرَّحِيمِ مَٰلِكِ يَوْمِ ٱلدِّينِ';
    const verse = QuranAyah(
      globalNumber: 3,
      numberInSurah: 3,
      text: '$phrase $phrase $phrase $phrase',
      audioUrl: Uri(scheme: 'https', host: 'cdn.islamic.network', path: '/quran/audio/128/ar.alafasy/3.mp3'),
    );

    final pages = QuranSixteenLineLayout.buildPages(
      ayahs: [verse],
      maxWidth: 140,
      textStyle: const TextStyle(fontSize: 22),
    );
    final allLines = pages.expand((page) => page).join(' ');
    expect(pages.every((page) => page.length == 16), isTrue);
    for (final word in phrase.split(' ')) {
      expect(allLines, contains(word));
    }
    expect(allLines, contains('۝3'));
  });
}
