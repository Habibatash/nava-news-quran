import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Persistent image cache used by news cards and article pages.
class NewsImageCache {
  NewsImageCache._();

  static final Map<String, Future<File?>> _inFlight = {};

  static Future<File?> load(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return Future.value(null);
    }
    final key = _stableHash(rawUrl);
    return _inFlight.putIfAbsent(key, () => _loadFile(uri, key)).whenComplete(() {
      _inFlight.remove(key);
    });
  }

  static Future<File?> _loadFile(Uri uri, String key) async {
    try {
      final directory = await getApplicationSupportDirectory();
      final cacheDirectory = Directory('${directory.path}/nava_news_images');
      if (!await cacheDirectory.exists()) {
        await cacheDirectory.create(recursive: true);
      }
      final file = File('${cacheDirectory.path}/$key.img');
      if (await file.exists() && await file.length() > 0) return file;

      final response = await http.get(uri).timeout(const Duration(seconds: 25));
      if (response.statusCode != 200 ||
          response.bodyBytes.isEmpty ||
          response.bodyBytes.length > 10 * 1024 * 1024) {
        return null;
      }
      final contentType = response.headers['content-type']?.toLowerCase() ?? '';
      if (!contentType.startsWith('image/')) return null;

      final temporary = File('${file.path}.tmp');
      await temporary.writeAsBytes(response.bodyBytes, flush: true);
      if (await file.exists()) await file.delete();
      return await temporary.rename(file.path);
    } catch (_) {
      return null;
    }
  }

  static String _stableHash(String value) {
    var hash = 0x811c9dc5;
    for (final byte in value.codeUnits) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
