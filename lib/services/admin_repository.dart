import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../app/app_config.dart';
import '../models/news_category.dart';

class AdminRepository {
  SupabaseClient get _client {
    if (!AppConfig.supabaseInitialized) throw StateError('Supabase is not configured.');
    return Supabase.instance.client;
  }
  User? get currentUser => AppConfig.supabaseInitialized ? Supabase.instance.client.auth.currentUser : null;
  String? get currentUserId => currentUser?.id;

  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email.trim(), password: password);
  }
  Future<void> sendPasswordRecovery(String email) async {
    final value = email.trim();
    if (!value.contains('@')) throw ArgumentError('A valid email address is required.');
    await _client.auth.resetPasswordForEmail(value, redirectTo: AppConfig.authRedirectUrl);
  }

  Future<void> updatePassword(String password) async {
    if (password.length < 8) throw ArgumentError('Password must be at least 8 characters.');
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  Future<void> signOut() async => _client.auth.signOut();

  Future<String> currentRole() async {
    final user = currentUser;
    if (user == null) return 'guest';
    final profile = await _client.from('user_profiles').select('role').eq('user_id', user.id).maybeSingle();
    final role = profile?['role'];
    return role is String ? role : 'reader';
  }

  Future<List<Map<String, dynamic>>> loadUserProfiles() async {
    final rows = await _client.from('user_profiles')
        .select('user_id,username,display_name,role,created_at')
        .order('created_at', ascending: false).limit(300);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList(growable: false);
  }

  Future<void> updateUserRole({required String userId, required String role}) async {
    final actor = currentUser;
    if (actor == null) throw StateError('Authentication is required.');
    if (await currentRole() != 'admin') throw StateError('Administrator permission is required.');
    if (userId == actor.id) throw StateError('You cannot change your own role here.');
    if (!{'reader', 'editor', 'admin'}.contains(role)) throw ArgumentError.value(role, 'role', 'Unsupported role.');
    await _client.from('user_profiles').update({'role': role}).eq('user_id', userId);
  }

  Future<List<NewsCategory>> loadCategories() async {
    final rows = await _client.from('categories')
        .select('id,slug,name_ps,name_fa,name_en,name_ar')
        .eq('is_active', true).order('sort_order');
    return rows.map(NewsCategory.fromMap).toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> loadArticles() async {
    final rows = await _client.from('articles').select(
      'id,title,title_fa,title_en,title_ar,summary,body,category_id,cover_image_url,video_url,'
      'status,is_breaking,is_featured,view_count,created_at,published_at,categories(name_ps)',
    ).order('created_at', ascending: false).limit(200);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> loadPendingComments({int limit = 100}) async {
    final rows = await _client.from('article_comments')
        .select('id,article_id,user_id,body,status,created_at,articles(title)')
        .eq('status', 'pending').order('created_at').limit(limit);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList(growable: false);
  }

  Future<void> moderateComment({required int commentId, required String status}) async {
    if (currentUser == null) throw StateError('Sign in is required to moderate comments.');
    if (!{'published', 'rejected'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported moderation status.');
    }
    await _client.from('article_comments').update({'status': status})
        .eq('id', commentId).eq('status', 'pending');
  }

  Future<void> deleteArticle(int id) async {
    if (currentUser == null) throw StateError('Sign in is required to delete articles.');
    await _client.from('articles').delete().eq('id', id);
  }

  Future<String> uploadCoverImage(XFile file) async {
    final user = currentUser;
    if (user == null) throw StateError('Sign in is required to upload media.');
    final Uint8List bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw StateError('The selected image is empty.');
    if (bytes.length > 15 * 1024 * 1024) throw StateError('Image must be 15 MB or smaller.');
    final extension = _safeExtension(file.name);
    final contentType = _imageContentType(extension);
    if (contentType == null || !_hasValidImageSignature(bytes, extension)) {
      throw StateError('The image content does not match a supported JPG, PNG, WEBP, or AVIF file.');
    }
    final path = 'covers/${user.id}/${DateTime.now().microsecondsSinceEpoch}.$extension';
    await _client.storage.from('nava-media').uploadBinary(
      path, bytes,
      fileOptions: FileOptions(contentType: contentType, cacheControl: '3600', upsert: false),
    );
    return _client.storage.from('nava-media').getPublicUrl(path);
  }

  Future<void> saveArticle({
    int? id,
    required int categoryId,
    required String title,
    required String summary,
    required String body,
    String titleFa = '',
    String titleEn = '',
    String titleAr = '',
    String summaryFa = '',
    String summaryEn = '',
    String summaryAr = '',
    String bodyFa = '',
    String bodyEn = '',
    String bodyAr = '',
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
    final cleanTitle = title.trim();
    final cleanBody = body.trim();
    if (cleanTitle.isEmpty || cleanTitle.length > 240) {
      throw ArgumentError('The Pashto headline must contain 1 to 240 characters.');
    }
    if (cleanBody.isEmpty || cleanBody.length > 100000) {
      throw ArgumentError('The Pashto article text must contain 1 to 100000 characters.');
    }
    final cover = _optionalHttpsUrl(coverImageUrl, 'cover image');
    final video = _optionalHttpsUrl(videoUrl, 'video');
    final now = DateTime.now().toUtc().toIso8601String();
    String? optionalText(String value, int maxLength, String label) {
      final text = value.trim();
      if (text.length > maxLength) throw ArgumentError('$label must be $maxLength characters or fewer.');
      return text.isEmpty ? null : text;
    }
    final payload = <String, dynamic>{
      'category_id': categoryId,
      'title': cleanTitle,
      'title_fa': optionalText(titleFa, 240, 'Dari headline'),
      'title_en': optionalText(titleEn, 240, 'English headline'),
      'title_ar': optionalText(titleAr, 240, 'Arabic headline'),
      'summary': optionalText(summary, 1000, 'Pashto summary'),
      'summary_fa': optionalText(summaryFa, 1000, 'Dari summary'),
      'summary_en': optionalText(summaryEn, 1000, 'English summary'),
      'summary_ar': optionalText(summaryAr, 1000, 'Arabic summary'),
      'body': cleanBody,
      'body_fa': optionalText(bodyFa, 100000, 'Dari body'),
      'body_en': optionalText(bodyEn, 100000, 'English body'),
      'body_ar': optionalText(bodyAr, 100000, 'Arabic body'),
      'cover_image_url': cover,
      'video_url': video,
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
      'published_at': status == 'published' ? DateTime.now().toUtc().toIso8601String() : null,
    }).eq('id', id);
  }

  static String? _optionalHttpsUrl(String raw, String label) {
    final value = raw.trim();
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw ArgumentError('The $label link must be a valid HTTPS URL.');
    }
    return uri.toString();
  }

  static String _safeExtension(String name) {
    final extension = name.split('.').last.toLowerCase();
    return {'jpg', 'jpeg', 'png', 'webp', 'avif'}.contains(extension)
        ? (extension == 'jpeg' ? 'jpg' : extension) : '';
  }
  static String? _imageContentType(String extension) => switch (extension) {
    'jpg' => 'image/jpeg', 'png' => 'image/png', 'webp' => 'image/webp', 'avif' => 'image/avif', _ => null,
  };
  static bool _hasValidImageSignature(Uint8List bytes, String extension) {
    bool matches(int offset, List<int> signature) {
      if (bytes.length < offset + signature.length) return false;
      for (var index = 0; index < signature.length; index++) {
        if (bytes[offset + index] != signature[index]) return false;
      }
      return true;
    }
    return switch (extension) {
      'jpg' => matches(0, const [0xFF, 0xD8, 0xFF]),
      'png' => matches(0, const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
      'webp' => matches(0, const [0x52, 0x49, 0x46, 0x46]) && matches(8, const [0x57, 0x45, 0x42, 0x50]),
      'avif' => bytes.length >= 12 && matches(4, const [0x66, 0x74, 0x79, 0x70]) &&
          (matches(8, const [0x61, 0x76, 0x69, 0x66]) || matches(8, const [0x61, 0x76, 0x69, 0x73])),
      _ => false,
    };
  }
}
