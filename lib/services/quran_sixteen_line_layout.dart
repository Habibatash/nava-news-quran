import 'package:flutter/material.dart';

import '../models/quran_models.dart';

/// Reflows the unchanged Uthmani ayah text into sixteen readable display rows
/// per screen page. This is a responsive reading layout, not a reproduction
/// of the proprietary Taj Company 548-page line-break geometry.
class QuranSixteenLineLayout {
  QuranSixteenLineLayout._();

  static const int linesPerPage = 16;

  static List<List<String>> buildPages({
    required List<QuranAyah> ayahs,
    required double maxWidth,
    required TextStyle textStyle,
  }) {
    if (ayahs.isEmpty) return List.unmodifiable([List<String>.filled(linesPerPage, '')]);

    final lines = <String>[];
    var currentLine = '';

    bool fits(String value) {
      final painter = TextPainter(
        text: TextSpan(text: value, style: textStyle),
        textDirection: TextDirection.rtl,
        maxLines: 1,
      )..layout(maxWidth: maxWidth);
      return !painter.didExceedMaxLines;
    }

    void finishLine() {
      final value = currentLine.trim();
      if (value.isNotEmpty) lines.add(value);
      currentLine = '';
    }

    for (final ayah in ayahs) {
      final words = ayah.text.trim().split(RegExp(r'\s+'));
      for (var index = 0; index < words.length; index++) {
        final isLastWord = index == words.length - 1;
        final word = words[index];
        final token = isLastWord ? '$word ۝${ayah.numberInSurah}' : word;
        final candidate = currentLine.isEmpty ? token : '$currentLine $token';

        if (currentLine.isNotEmpty && !fits(candidate)) {
          finishLine();
        }

        if (currentLine.isEmpty) {
          currentLine = token;
        } else {
          currentLine = '$currentLine $token';
        }

        if (isLastWord) finishLine();
      }
    }
    finishLine();

    final pages = <List<String>>[];
    for (var offset = 0; offset < lines.length; offset += linesPerPage) {
      final page = lines.skip(offset).take(linesPerPage).toList(growable: true);
      while (page.length < linesPerPage) {
        page.add('');
      }
      pages.add(List.unmodifiable(page));
    }
    if (pages.isEmpty) {
      pages.add(List.unmodifiable(List<String>.filled(linesPerPage, '')));
    }
    return List.unmodifiable(pages);
  }
}
