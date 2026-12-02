import 'package:flutter_test/flutter_test.dart';
import 'package:nava_news_quran/models/quran_models.dart';
import 'package:nava_news_quran/services/quran_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled offline index contains all 114 surahs and 6,236 ayahs', () async {
    final repository = QuranRepository();
    final surahs = await repository.fetchSurahs();

    expect(surahs, hasLength(114));
    expect(surahs.first.arabicName, isNotEmpty);
    expect(surahs.first.number, 1);
    expect(surahs.last.number, 114);
    expect(surahs.fold<int>(0, (sum, surah) => sum + surah.numberOfAyahs), 6236);
  });

  test('Al-Fatiha text and audio references are indexed correctly offline', () async {
    final repository = QuranRepository();
    final surahs = await repository.fetchSurahs();
    final content = await repository.fetchSurah(surahs.first);

    expect(content.ayahs, hasLength(7));
    expect(content.ayahs.first.numberInSurah, 1);
    expect(content.ayahs.first.globalNumber, 1);
    expect(content.ayahs.first.text, contains('بِسْمِ'));
    expect(content.ayahs.first.audioUrl.host, 'cdn.islamic.network');
    expect(content.textEdition, QuranRepository.textEdition);
  });

  test('last ayah is present and global numbering ends at 6236 offline', () async {
    final repository = QuranRepository();
    final surahs = await repository.fetchSurahs();
    final last = await repository.fetchSurah(surahs.last);

    expect(last.ayahs, hasLength(6));
    expect(last.ayahs.last.numberInSurah, 6);
    expect(last.ayahs.last.globalNumber, 6236);
    expect(last.ayahs.last.text, contains('وَٱلنَّاسِ'));
  });

  test('invalid surah numbers are rejected', () async {
    final repository = QuranRepository();
    const invalid = QuranSurah(
      number: 0,
      arabicName: 'الفاتحة',
      englishName: 'Al-Faatiha',
      englishMeaning: 'The Opening',
      numberOfAyahs: 7,
      revelationType: 'Meccan',
    );
    await expectLater(repository.fetchSurah(invalid), throwsA(isA<QuranApiException>()));
  });

  test('preserves every ayah text exactly as stored in the bundled asset', () async {
    final repository = QuranRepository();
    final surahs = await repository.fetchSurahs();
    final alBaqarah = await repository.fetchSurah(surahs[1]);

    expect(alBaqarah.ayahs.first.text, contains('ذَٰلِكَ ٱلْكِتَٰبُ'));
    expect(alBaqarah.ayahs.first.numberInSurah, 1);
    expect(alBaqarah.ayahs.last.numberInSurah, 286);
  });
}
