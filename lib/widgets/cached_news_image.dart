import 'dart:io';

import 'package:flutter/material.dart';

import '../services/news_image_cache.dart';

class CachedNewsImage extends StatefulWidget {
  const CachedNewsImage({
    super.key,
    required this.url,
    required this.width,
    required this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
  });

  final String url;
  final double width;
  final double height;
  final BoxFit fit;
  final Widget? placeholder;

  @override
  State<CachedNewsImage> createState() => _CachedNewsImageState();
}

class _CachedNewsImageState extends State<CachedNewsImage> {
  late Future<File?> _fileFuture;

  @override
  void initState() {
    super.initState();
    _fileFuture = NewsImageCache.load(widget.url);
  }

  @override
  void didUpdateWidget(covariant CachedNewsImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _fileFuture = NewsImageCache.load(widget.url);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: FutureBuilder<File?>(
        future: _fileFuture,
        builder: (context, snapshot) {
          final file = snapshot.data;
          if (file != null) {
            return Image.file(
              file,
              width: widget.width,
              height: widget.height,
              fit: widget.fit,
              errorBuilder: (_, __, ___) =>
                  widget.placeholder ?? const Icon(Icons.broken_image_outlined),
            );
          }
          return widget.placeholder ??
              Container(
                width: widget.width,
                height: widget.height,
                alignment: Alignment.center,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: snapshot.connectionState == ConnectionState.waiting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.image_not_supported_outlined),
              );
        },
      ),
    );
  }
}
