import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../l10n/nava_strings.dart';
import '../models/quran_models.dart';
import '../services/quran_repository.dart';
import '../services/quran_sixteen_line_layout.dart';
import '../widgets/empty_state.dart';

class QuranSurahReaderScreen extends StatefulWidget {
  const QuranSurahReaderScreen({
    super.key,
    required this.surah,
    required this.initialAyah,
    required this.onProgress,
  });

  final QuranSurah surah;
  final int initialAyah;
  final ValueChanged<int> onProgress;

  @override
  State<QuranSurahReaderScreen> createState() => _QuranSurahReaderScreenState();
}

class _QuranSurahReaderScreenState extends State<QuranSurahReaderScreen> {
  final QuranRepository _repository = QuranRepository();
  final AudioPlayer _player = AudioPlayer();

  late Future<QuranSurahContent> _contentFuture;
  StreamSubscription<int?>? _indexSubscription;
  StreamSubscription<PlayerException>? _errorSubscription;

  int _currentIndex = 0;
  int? _preparedSurahNumber;
  bool _preparingAudio = false;
  String? _audioError;
  bool _sixteenLineMode = false;
  int _mushafPage = 0;
  final PageController _mushafPageController = PageController();

  @override
  void initState() {
    super.initState();
    _currentIndex = (widget.initialAyah - 1)
        .clamp(0, widget.surah.numberOfAyahs - 1)
        .toInt();
    _contentFuture = _repository.fetchSurah(widget.surah);

    _indexSubscription = _player.currentIndexStream.listen((index) {
      if (index == null || !mounted) return;
      setState(() => _currentIndex = index);
      widget.onProgress(index + 1);
    });

    _errorSubscription = _player.errorStream.listen((error) {
      if (!mounted) return;
      setState(() {
        _audioError = NavaStrings.of(context).errorMessage(error);
        _preparingAudio = false;
      });
    });
  }

  @override
  void dispose() {
    _indexSubscription?.cancel();
    _errorSubscription?.cancel();
    _mushafPageController.dispose();
    unawaited(_player.dispose());
    _repository.close();
    super.dispose();
  }

  Future<void> _playFrom(QuranSurahContent content, int index) async {
    if (index < 0 || index >= content.ayahs.length || _preparingAudio) return;
    setState(() {
      _preparingAudio = true;
      _audioError = null;
      _currentIndex = index;
    });
    widget.onProgress(index + 1);

    try {
      if (_preparedSurahNumber != content.surah.number) {
        final sources = content.ayahs
            .map((ayah) => AudioSource.uri(
                  ayah.audioUrl,
                  tag: ayah.numberInSurah,
                ))
            .toList(growable: false);

        await _player.setAudioSources(
          sources,
          initialIndex: index,
          initialPosition: Duration.zero,
        );
        _preparedSurahNumber = content.surah.number;
      } else {
        await _player.seek(Duration.zero, index: index);
      }

      if (!mounted) return;
      setState(() => _preparingAudio = false);
      unawaited(_player.play());
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _preparingAudio = false;
        _audioError = NavaStrings.of(context).get('quran_audio_error');
      });
    }
  }

  Future<void> _togglePlayback(QuranSurahContent content) async {
    if (_player.playing) {
      await _player.pause();
      return;
    }
    if (_preparedSurahNumber == content.surah.number) {
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero, index: 0);
      }
      unawaited(_player.play());
    } else {
      await _playFrom(content, 0);
    }
  }

  Future<void> _skipTo(int index, QuranSurahContent content) async {
    if (index < 0 || index >= content.ayahs.length) return;
    if (_preparedSurahNumber != content.surah.number) {
      await _playFrom(content, index);
      return;
    }
    await _player.seek(Duration.zero, index: index);
    widget.onProgress(index + 1);
  }

  Widget _buildPlayer(
    BuildContext context,
    QuranSurahContent content,
    NavaStrings strings,
  ) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(top: BorderSide(color: theme.dividerColor)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.headphones_rounded, size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${strings.get('quran_reciter')}: ${content.reciterName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${_currentIndex + 1} / ${content.ayahs.length}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            if (_audioError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Text(
                  _audioError!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: strings.get('quran_previous_ayah'),
                  onPressed: _currentIndex > 0
                      ? () => _skipTo(_currentIndex - 1, content)
                      : null,
                  icon: const Icon(Icons.skip_previous_rounded),
                  iconSize: 30,
                ),
                const SizedBox(width: 10),
                StreamBuilder<PlayerState>(
                  stream: _player.playerStateStream,
                  builder: (context, snapshot) {
                    final playing = snapshot.data?.playing ?? false;
                    final loading = _preparingAudio ||
                        snapshot.data?.processingState == ProcessingState.loading ||
                        snapshot.data?.processingState == ProcessingState.buffering;
                    return SizedBox(
                      width: 54,
                      height: 54,
                      child: FilledButton(
                        onPressed: loading ? null : () => _togglePlayback(content),
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.zero,
                          shape: const CircleBorder(),
                        ),
                        child: loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                size: 31,
                              ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 10),
                IconButton(
                  tooltip: strings.get('quran_next_ayah'),
                  onPressed: _currentIndex < content.ayahs.length - 1
                      ? () => _skipTo(_currentIndex + 1, content)
                      : null,
                  icon: const Icon(Icons.skip_next_rounded),
                  iconSize: 30,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              strings.get('quran_audio_rights'),
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildSixteenLineReader(
    BuildContext context,
    QuranSurahContent content,
  ) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final lineStyle = theme.textTheme.bodyLarge!.copyWith(
          fontSize: 23,
          height: 1.2,
          fontWeight: FontWeight.w500,
        );
        final pages = QuranSixteenLineLayout.buildPages(
          ayahs: content.ayahs,
          maxWidth: (constraints.maxWidth - 64).clamp(120, 1200).toDouble(),
          textStyle: lineStyle,
        );
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.get('quran_sixteen_lines'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    '${_mushafPage + 1} / ${pages.length}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _mushafPageController,
                itemCount: pages.length,
                onPageChanged: (page) {
                  if (mounted) setState(() => _mushafPage = page);
                },
                itemBuilder: (context, pageIndex) {
                  return Container(
                    margin: const EdgeInsets.fromLTRB(10, 4, 10, 12),
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFAEC),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFD9C79F)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 9,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          content.surah.arabicName,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            color: Color(0xFF4A3923),
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Divider(color: Color(0xFFD9C79F), height: 18),
                        Expanded(
                          child: Column(
                            children: [
                              for (final line in pages[pageIndex])
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.center,
                                    child: line.isEmpty
                                        ? const SizedBox.shrink()
                                        : FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Directionality(
                                              textDirection: TextDirection.rtl,
                                              child: Text(
                                                line,
                                                maxLines: 1,
                                                textAlign: TextAlign.center,
                                                style: lineStyle.copyWith(
                                                  color: const Color(0xFF2D241A),
                                                ),
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Divider(color: Color(0xFFD9C79F), height: 16),
                        Text(
                          strings.get('quran_16line_note'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF776A55),
                            fontSize: 10,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildReader(BuildContext context, QuranSurahContent content) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(content.surah.englishName),
            Text(
              content.surah.arabicName,
              textDirection: TextDirection.rtl,
              style: theme.textTheme.labelSmall?.copyWith(color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: strings.get(
              _sixteenLineMode ? 'quran_ayah_view' : 'quran_sixteen_lines',
            ),
            onPressed: () {
              final enableSixteenLineMode = !_sixteenLineMode;
              if (enableSixteenLineMode) {
                unawaited(_player.pause());
              }
              setState(() {
                _sixteenLineMode = enableSixteenLineMode;
                _mushafPage = 0;
                if (_mushafPageController.hasClients) {
                  _mushafPageController.jumpToPage(0);
                }
              });
            },
            icon: Icon(
              _sixteenLineMode ? Icons.format_list_bulleted_rounded : Icons.menu_book_rounded,
            ),
          ),
          if (!_sixteenLineMode)
            IconButton(
              tooltip: strings.get('quran_play_surah'),
              onPressed: () => _playFrom(content, 0),
              icon: const Icon(Icons.play_circle_outline_rounded),
            ),
        ],
      ),
      body: _sixteenLineMode
          ? _buildSixteenLineReader(context, content)
          : ListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 22),
        itemCount: content.ayahs.length + 1,
        itemBuilder: (context, itemIndex) {
          if (itemIndex == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${content.surah.number}. ${content.surah.englishName}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Text(
                            '${content.ayahs.length} ${strings.get('quran_ayahs')}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        content.surah.arabicName,
                        textDirection: TextDirection.rtl,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Divider(height: 22),
                      Text(
                        strings.get('quran_source_note'),
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final index = itemIndex - 1;
          final ayah = content.ayahs[index];
          final isCurrent = _preparedSurahNumber == content.surah.number &&
              _currentIndex == index;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              color: isCurrent
                  ? theme.colorScheme.primaryContainer.withValues(alpha: 0.55)
                  : null,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _playFrom(content, index),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 15, 12, 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              ayah.numberInSurah.toString(),
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            isCurrent
                                ? Icons.volume_up_rounded
                                : Icons.play_circle_outline_rounded,
                            color: theme.colorScheme.primary,
                            size: 23,
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          ayah.text,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 25,
                            height: 2.0,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: _sixteenLineMode ? null : _buildPlayer(context, content, strings),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    return FutureBuilder<QuranSurahContent>(
      future: _contentFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: Text(widget.surah.englishName)),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 14),
                  Text(strings.get('quran_loading')),
                ],
              ),
            ),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: Text(widget.surah.englishName)),
            body: EmptyState(
              icon: Icons.verified_outlined,
              title: strings.get('quran_integrity_error_title'),
              message: strings.get('quran_integrity_error_body'),
              actionLabel: strings.get('retry'),
              onAction: () => setState(() {
                _contentFuture = _repository.fetchSurah(widget.surah);
              }),
            ),
          );
        }
        return _buildReader(context, snapshot.data!);
      },
    );
  }
}
