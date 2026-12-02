import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../l10n/nava_strings.dart';

/// Plays direct HTTPS streams (MP4/HLS) and YouTube links inside the article.
class ArticleVideoPlayer extends StatefulWidget {
  const ArticleVideoPlayer({
    super.key,
    required this.url,
    required this.onOpenExternal,
  });

  final String url;
  final VoidCallback onOpenExternal;

  @override
  State<ArticleVideoPlayer> createState() => _ArticleVideoPlayerState();
}

class _ArticleVideoPlayerState extends State<ArticleVideoPlayer> {
  VideoPlayerController? _streamController;
  YoutubePlayerController? _youtubeController;
  StreamSubscription<YoutubePlayerValue>? _youtubeSubscription;
  String? _error;

  @override
  void initState() {
    super.initState();
    final youtubeId = _youtubeVideoId(widget.url);
    if (youtubeId != null) {
      final controller = YoutubePlayerController.fromVideoId(
        videoId: youtubeId,
        autoPlay: false,
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: true,
          privacyEnhancedMode: true,
        ),
      );
      _youtubeController = controller;
      _youtubeSubscription = controller.stream.listen((value) {
        if (value.hasError && mounted && _error == null) {
          setState(() => _error = 'unavailable');
        }
      });
    } else {
      unawaited(_initializeStream());
    }
  }

  static String? _youtubeVideoId(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme != 'https') return null;
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    String? id;

    if (host == 'youtu.be') {
      id = uri.pathSegments.isEmpty ? null : uri.pathSegments.first;
    } else if (host == 'youtube.com' ||
        host == 'm.youtube.com' ||
        host == 'music.youtube.com' ||
        host == 'youtube-nocookie.com') {
      id = uri.queryParameters['v'];
      if (id == null) {
        final segments = uri.pathSegments;
        for (var index = 0; index < segments.length - 1; index++) {
          if (const {'embed', 'shorts', 'live', 'v'}.contains(segments[index])) {
            id = segments[index + 1];
            break;
          }
        }
      }
    }

    if (id == null || !RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id)) {
      return null;
    }
    return id;
  }

  Future<void> _initializeStream() async {
    final uri = Uri.tryParse(widget.url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      if (mounted) setState(() => _error = 'invalid');
      return;
    }

    final controller = VideoPlayerController.networkUrl(
      uri,
      videoPlayerOptions: const VideoPlayerOptions(mixWithOthers: true),
    );
    _streamController = controller;
    try {
      await controller.initialize().timeout(const Duration(seconds: 35));
      await controller.setLooping(false);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _error = 'unavailable');
    }
  }

  @override
  void dispose() {
    final stream = _streamController;
    if (stream != null) unawaited(stream.dispose());
    final youtubeSubscription = _youtubeSubscription;
    if (youtubeSubscription != null) {
      unawaited(youtubeSubscription.cancel());
    }
    final youtube = _youtubeController;
    if (youtube != null) unawaited(youtube.close());
    super.dispose();
  }

  String _duration(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${value.inHours > 0 ? '${value.inHours.toString().padLeft(2, '0')}:' : ''}$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);

    final youtube = _youtubeController;
    final controller = _streamController;
    if (_error != null) {
      return Card(
        color: theme.colorScheme.surfaceContainerHighest,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.video_file_outlined, size: 36),
              const SizedBox(height: 8),
              Text(
                strings.get(_error == 'invalid'
                    ? 'video_invalid_link'
                    : 'video_inline_unavailable'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: widget.onOpenExternal,
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(strings.get('video_open_external')),
              ),
            ],
          ),
        ),
      );
    }

    if (youtube != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: YoutubePlayer(
          controller: youtube,
          aspectRatio: 16 / 9,
        ),
      );
    }

    if (controller == null || !controller.value.isInitialized) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            color: Colors.black,
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 10),
                Text(
                  strings.get('video_loading'),
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: ColoredBox(
            color: Colors.black,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AspectRatio(
                  aspectRatio: value.aspectRatio > 0 ? value.aspectRatio : 16 / 9,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      VideoPlayer(controller),
                      if (value.isBuffering)
                        const CircularProgressIndicator(color: Colors.white),
                      if (!value.isPlaying)
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withValues(alpha: 0.65),
                            foregroundColor: Colors.white,
                          ),
                          iconSize: 36,
                          onPressed: controller.play,
                          icon: const Icon(Icons.play_arrow_rounded),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 2, 10, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          if (value.isPlaying) {
                            controller.pause();
                          } else {
                            controller.play();
                          }
                        },
                        color: Colors.white,
                        icon: Icon(
                          value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        ),
                      ),
                      Text(
                        _duration(value.position),
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: VideoProgressIndicator(
                          controller,
                          allowScrubbing: true,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          colors: VideoProgressColors(
                            playedColor: theme.colorScheme.primary,
                            bufferedColor: Colors.white54,
                            backgroundColor: Colors.white24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _duration(value.duration),
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
