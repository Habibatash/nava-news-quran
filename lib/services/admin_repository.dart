import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/app_config.dart';
import '../models/news_category.dart';

class AdminRepository {
  SupabaseClient get _client {
    if (!AppConfig.supabaseInitialized) {
      throw StateError('Supabase is not configured.');
    }
    return Supabase.instance.client;
  }

  User? get currentUser =>
      AppConfig.supabaseInitialized ? Supabase.instance.client.auth.currentUser : null;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<String> currentRole() async {
    final user = currentUser;
    if (user == null) return 'guest';

    final profile = await _client
        .from('user_profiles')
        .select('role')
        .eq('user_id', user.id)
        .maybeSingle();

    final role = profile?['role'];
    return role is String ? role : 'reader';
  }

  Future<List<NewsCategory>> loadCategories() async {
    final rows = await _client
        .from('categories')
        .select('id,slug,name_ps,name_fa,name_en,name_ar')
        .eq('is_active', true)
        .order('sort_order');

    return rows.map(NewsCategory.fromMap).toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> loadArticles() async {
    final rows = await _client
        .from('articles')
        .select('id,title,summary,body,category_id,cover_image_url,video_url,status,is_breaking,is_featured,created_at,published_at,'
            'categories(name_ps)')
        .order('created_at', ascending: false)
        .limit(100);

    return rows.map((row) => Map<String, dynamic>.from(row)).toList(growable: false);
  }

  Future<String> uploadCoverImage(XFile file) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in is required to upload media.');

    final Uint8List bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw StateError('The selected image is empty.');
    if (bytes.length > 15 * 1024 * 1024) {
      throw StateError('Image must be 15 MB or smaller.');
    }

    final extension = _safeExtension(file.name);
    final contentType = _imageContentType(extension);
    if (contentType == null) {
      throw StateError('Choose a JPG, PNG, WEBP, or AVIF image.');
    }

    final path = 'covers/${user.id}/${DateTime.now().microsecondsSinceEpoch}.$extension';
    await _client.storage.from('nava-media').uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        contentType: contentType,
        cacheControl: '3600',
        upsert: false,
      ),
    );
    return _client.storage.from('nava-media').getPublicUrl(path);
  }

  Future<void> saveArticle({
    int? id,
    required int categoryId,
    required String title,
    required String summary,
    required String body,
    required String coverImageUrl,
    required String videoUrl,
    required bool isBreaking,
    required bool isFeatured,
    required String status,
  }) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in is required to edit articles.');
    if (!{'draft', 'published', 'archived'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported article status.');
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final payload = <String, dynamic>{
      'category_id': categoryId,
      'title': title.trim(),
      'summary': summary.trim().isEmpty ? null : summary.trim(),
      'body': body.trim(),
      'cover_image_url': coverImageUrl.trim().isEmpty ? null : coverImageUrl.trim(),
      'video_url': videoUrl.trim().isEmpty ? null : videoUrl.trim(),
      'is_breaking': isBreaking,
      'is_featured': isFeatured,
      'status': status,
      'author_id': user.id,
      'published_at': status == 'published' ? now : null,
    };

    if (id == null) {
      payload['created_at'] = now;
      await _client.from('articles').insert(payload);
    } else {
      await _client.from('articles').update(payload).eq('id', id);
    }
  }

  Future<void> updateArticleStatus(int id, String status) async {
    if (!{'draft', 'published', 'archived'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported article status.');
    }
    await _client.from('articles').update({
      'status': status,
      'published_at': status == 'published'
          ? DateTime.now().toUtc().toIso8601String()
          : null,
    }).eq('id', id);
  }

  static String _safeExtension(String name) {
    final extension = name.split('.').last.toLowerCase();
    return {'jpg', 'jpeg', 'png', 'webp', 'avif'}.contains(extension)
        ? (extension == 'jpeg' ? 'jpg' : extension)
        : '';
  }

  static String? _imageContentType(String extension) => switch (extension) {
        'jpg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        'avif' => 'image/avif',
        _ => null,
      };
}
