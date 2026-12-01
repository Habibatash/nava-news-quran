class QuranSurah {
  const QuranSurah({
    required this.number,
    required this.arabicName,
    required this.englishName,
    required this.englishMeaning,
    required this.numberOfAyahs,
    required this.revelationType,
  });

  final int number;
  final String arabicName;
  final String englishName;
  final String englishMeaning;
  final int numberOfAyahs;
  final String revelationType;

  factory QuranSurah.fromJson(Map<String, dynamic> json) {
    final number = (json['number'] as num?)?.toInt();
    final count = (json['numberOfAyahs'] as num?)?.toInt();
    final arabicName = json['name'] as String?;
    final englishName = json['englishName'] as String?;
    final meaning = json['englishNameTranslation'] as String?;
    final revelation = json['revelationType'] as String?;

    if (number == null || number < 1 || number > 114 ||
        count == null || count < 1 ||
        arabicName == null || arabicName.isEmpty ||
        englishName == null || englishName.isEmpty ||
        meaning == null ||
        (revelation != 'Meccan' && revelation != 'Medinan')) {
      throw const FormatException('Invalid Quran surah metadata.');
    }

    return QuranSurah(
      number: number,
      arabicName: arabicName,
      englishName: englishName,
      englishMeaning: meaning,
      numberOfAyahs: count,
      revelationType: revelation!,
    );
  }
}

class QuranAyah {
  const QuranAyah({
    required this.globalNumber,
    required this.numberInSurah,
    required this.text,
    required this.audioUrl,
  });

  final int globalNumber;
  final int numberInSurah;
  final String text;
  final Uri audioUrl;

  factory QuranAyah.fromJson({
    required Map<String, dynamic> textJson,
    required Map<String, dynamic> audioJson,
  }) {
    final globalNumber = (textJson['number'] as num?)?.toInt();
    final numberInSurah = (textJson['numberInSurah'] as num?)?.toInt();
    final audioGlobalNumber = (audioJson['number'] as num?)?.toInt();
    final audioNumberInSurah = (audioJson['numberInSurah'] as num?)?.toInt();
    final text = textJson['text'] as String?;
    final rawAudio = audioJson['audio'] as String?;

    if (globalNumber == null || numberInSurah == null || numberInSurah < 1 ||
        audioGlobalNumber != globalNumber ||
        audioNumberInSurah != numberInSurah ||
        text == null || text.trim().isEmpty || rawAudio == null) {
      throw const FormatException('Invalid Quran ayah data.');
    }

    final audioUrl = Uri.tryParse(rawAudio);
    if (audioUrl == null ||
        audioUrl.scheme != 'https' ||
        audioUrl.host != 'cdn.islamic.network' ||
        !audioUrl.path.startsWith('/quran/audio/') ||
        !audioUrl.path.contains('/ar.alafasy/')) {
      throw const FormatException('Unverified Quran recitation URL.');
    }

    return QuranAyah(
      globalNumber: globalNumber,
      numberInSurah: numberInSurah,
      text: text,
      audioUrl: audioUrl,
    );
  }
}

class QuranSurahContent {
  const QuranSurahContent({
    required this.surah,
    required this.ayahs,
    required this.textEdition,
    required this.audioEdition,
    required this.reciterName,
  });

  final QuranSurah surah;
  final List<QuranAyah> ayahs;
  final String textEdition;
  final String audioEdition;
  final String reciterName;
}
