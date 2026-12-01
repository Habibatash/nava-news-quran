import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/app_theme.dart';
import '../l10n/nava_strings.dart';
import '../models/quran_models.dart';
import '../services/quran_repository.dart';
import '../widgets/empty_state.dart';
import 'quran_surah_reader_screen.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  final QuranRepository _repository = QuranRepository();
  final TextEditingController _searchController = TextEditingController();

  late Future<List<QuranSurah>> _surahsFuture;
  String _query = '';
  int? _lastReadSurah;
  int? _lastReadAyah;

  @override
  void initState() {
    super.initState();
    _surahsFuture = _repository.fetchSurahs();
    _loadProgress();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _repository.close();
    super.dispose();
  }

  Future<void> _loadProgress() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _lastReadSurah = preferences.getInt('nava_quran_last_surah');
        _lastReadAyah = preferences.getInt('nava_quran_last_ayah');
      });
    } catch (_) {
      // Reading progress is optional; failure must not block reading.
    }
  }

  Future<void> _reload() async {
    final future = _repository.fetchSurahs();
    setState(() => _surahsFuture = future);
    try {
      await future;
    } catch (_) {
      // FutureBuilder renders the localized retry state.
    }
  }

  Future<void> _saveProgress(int surahNumber, int ayahNumber) async {
    if (mounted) {
      setState(() {
        _lastReadSurah = surahNumber;
        _lastReadAyah = ayahNumber;
      });
    }
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt('nava_quran_last_surah', surahNumber);
      await preferences.setInt('nava_quran_last_ayah', ayahNumber);
    } catch (_) {
      // The reader and audio player remain usable without saved progress.
    }
  }

  Future<void> _openSurah(
    QuranSurah surah, {
    int initialAyah = 1,
  }) async {
    await _saveProgress(surah.number, initialAyah);
    if (!mounted) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => QuranSurahReaderScreen(
          surah: surah,
          initialAyah: initialAyah,
          onProgress: (ayah) => unawaited(_saveProgress(surah.number, ayah)),
        ),
      ),
    );
  }

  List<QuranSurah> _filterSurahs(List<QuranSurah> surahs) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return surahs;
    return surahs.where((surah) {
      return surah.number.toString() == query ||
          surah.arabicName.contains(_query.trim()) ||
          surah.englishName.toLowerCase().contains(query) ||
          surah.englishMeaning.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.get('quran_title')),
        actions: [
          IconButton(
            tooltip: strings.get('refresh'),
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<List<QuranSurah>>(
        future: _surahsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return EmptyState(
              icon: Icons.menu_book_outlined,
              title: strings.get('quran_load_error_title'),
              message: strings.get('quran_load_error_body'),
              actionLabel: strings.get('retry'),
              onAction: _reload,
            );
          }

          final allSurahs = snapshot.data!;
          final surahs = _filterSurahs(allSurahs);
          QuranSurah? lastReadSurah;
          for (final surah in allSurahs) {
            if (surah.number == _lastReadSurah) {
              lastReadSurah = surah;
              break;
            }
          }
          final resumeSurah = lastReadSurah;

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                _QuranHero(strings: strings),
                const SizedBox(height: 16),
                if (resumeSurah != null) ...[
                  _LastReadCard(
                    surah: resumeSurah,
                    ayahNumber: _lastReadAyah ?? 1,
                    onTap: () => _openSurah(
                      resumeSurah,
                      initialAyah: _lastReadAyah ?? 1,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: strings.get('quran_search_hint'),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: strings.get('clear'),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.get('quran_surah_index'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '${surahs.length} / 114',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (surahs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      strings.get('quran_no_search_results'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                  )
                else
                  for (final surah in surahs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _SurahTile(
                        surah: surah,
                        onTap: () => _openSurah(surah),
                      ),
                    ),
                const SizedBox(height: 14),
                _QuranSourceNote(strings: strings),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QuranHero extends StatelessWidget {
  const _QuranHero({required this.strings});

  final NavaStrings strings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppTheme.deepNavy, AppTheme.purple, Color(0xFF155D78)],
        ),
      ),
      child: Column(
        children: [
          const Icon(Icons.menu_book_rounded, color: AppTheme.cyan, size: 36),
          const SizedBox(height: 12),
          const Text(
            'الْقُرْآنُ الْكَرِيمُ',
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: Colors.white,
              fontSize: 29,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            strings.get('quran_subtitle'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFDCE8FF), fontSize: 13),
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_rounded, color: AppTheme.cyan, size: 15),
                const SizedBox(width: 7),
                Text(
                  strings.get('online_only'),
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LastReadCard extends StatelessWidget {
  const _LastReadCard({
    required this.surah,
    required this.ayahNumber,
    required this.onTap,
  });

  final QuranSurah surah;
  final int ayahNumber;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(Icons.bookmark_outline, color: theme.colorScheme.primary),
        ),
        title: Text(
          strings.get('quran_last_read'),
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          '${surah.englishName} · ${strings.get('quran_ayah')} $ayahNumber',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Icon(Icons.play_arrow_rounded, color: theme.colorScheme.primary),
      ),
    );
  }
}

class _SurahTile extends StatelessWidget {
  const _SurahTile({required this.surah, required this.onTap});

  final QuranSurah surah;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);
    final revelation = surah.revelationType == 'Meccan'
        ? strings.get('quran_meccan')
        : strings.get('quran_medinan');

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Text(
                  surah.number.toString(),
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      surah.englishName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${surah.numberOfAyahs} ${strings.get('quran_ayahs')} · $revelation',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      surah.englishMeaning,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  surah.arabicName,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuranSourceNote extends StatelessWidget {
  const _QuranSourceNote({required this.strings});

  final NavaStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              strings.get('quran_source_note'),
              style: theme.textTheme.bodySmall?.copyWith(height: 1.55),
            ),
          ),
        ],
      ),
    );
  }
}
