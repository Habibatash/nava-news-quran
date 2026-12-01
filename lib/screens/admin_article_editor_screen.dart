import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/admin_strings.dart';
import '../models/news_category.dart';
import '../services/admin_repository.dart';

class AdminArticleEditorScreen extends StatefulWidget {
  const AdminArticleEditorScreen({super.key, this.article});

  final Map<String, dynamic>? article;

  @override
  State<AdminArticleEditorScreen> createState() => _AdminArticleEditorScreenState();
}

class _AdminArticleEditorScreenState extends State<AdminArticleEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = AdminRepository();
  final _title = TextEditingController();
  final _summary = TextEditingController();
  final _body = TextEditingController();
  final _coverUrl = TextEditingController();
  final _videoUrl = TextEditingController();

  late final Future<List<NewsCategory>> _categoriesFuture;
  int? _categoryId;
  bool _breaking = false;
  bool _featured = false;
  bool _busy = false;
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;

  bool get _isEditing => widget.article != null;

  @override
  void initState() {
    super.initState();
    final article = widget.article;
    _title.text = article?['title'] as String? ?? '';
    _summary.text = article?['summary'] as String? ?? '';
    _body.text = article?['body'] as String? ?? '';
    _coverUrl.text = article?['cover_image_url'] as String? ?? '';
    _videoUrl.text = article?['video_url'] as String? ?? '';
    _categoryId = (article?['category_id'] as num?)?.toInt();
    _breaking = article?['is_breaking'] == true;
    _featured = article?['is_featured'] == true;
    _categoriesFuture = _repository.loadCategories();
  }

  @override
  void dispose() {
    _title.dispose();
    _summary.dispose();
    _body.dispose();
    _coverUrl.dispose();
    _videoUrl.dispose();
    super.dispose();
  }

  Future<void> _chooseImage() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2200,
        imageQuality: 86,
      );
      if (image == null) return;

      final bytes = await image.readAsBytes();
      if (bytes.length > 15 * 1024 * 1024) {
        throw StateError(AdminStrings.of(context).get('image_too_large'));
      }
      if (!mounted) return;
      setState(() {
        _selectedImage = image;
        _selectedImageBytes = bytes;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    }
  }

  Future<void> _save(String status) async {
    if (!_formKey.currentState!.validate()) return;
    final categoryId = _categoryId;
    if (categoryId == null) return;

    setState(() => _busy = true);
    try {
      if (_selectedImage != null) {
        _coverUrl.text = await _repository.uploadCoverImage(_selectedImage!);
      }
      await _repository.saveArticle(
        id: (widget.article?['id'] as num?)?.toInt(),
        categoryId: categoryId,
        title: _title.text,
        summary: _summary.text,
        body: _body.text,
        coverImageUrl: _coverUrl.text,
        videoUrl: _videoUrl.text,
        isBreaking: _breaking,
        isFeatured: _featured,
        status: status,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AdminStrings.of(context).get('saved'))),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AdminStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? strings.get('edit_article') : strings.get('new_article')),
      ),
      body: FutureBuilder<List<NewsCategory>>(
        future: _categoriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(snapshot.error.toString(), textAlign: TextAlign.center),
              ),
            );
          }
          final categories = snapshot.data ?? const <NewsCategory>[];
          if (categories.isEmpty) {
            return Center(child: Text(strings.get('categories_missing')));
          }
          final categoryIds = categories.map((category) => category.id).whereType<int>().toSet();
          final currentCategory = categoryIds.contains(_categoryId)
              ? _categoryId
              : categories.first.id;

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
              children: [
                TextFormField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: strings.get('article_title'),
                    prefixIcon: const Icon(Icons.title),
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? strings.get('required_field')
                      : null,
                ),
                const SizedBox(height: 13),
                DropdownButtonFormField<int>(
                  initialValue: currentCategory,
                  decoration: InputDecoration(
                    labelText: strings.get('category'),
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                  items: [
                    for (final category in categories)
                      if (category.id != null)
                        DropdownMenuItem<int>(
                          value: category.id,
                          child: Text(category.namePs),
                        ),
                  ],
                  onChanged: (value) => setState(() => _categoryId = value),
                  validator: (value) => value == null ? strings.get('required_field') : null,
                ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: _summary,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: strings.get('article_summary'),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: _body,
                  minLines: 8,
                  maxLines: 18,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: strings.get('article_body'),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? strings.get('required_field')
                      : null,
                ),
                const SizedBox(height: 18),
                Text(
                  strings.get('cover_image'),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                if (_selectedImageBytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.memory(
                      _selectedImageBytes!,
                      height: 185,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  )
                else if (_coverUrl.text.trim().isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.network(
                      _coverUrl.text,
                      height: 185,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 100,
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                const SizedBox(height: 9),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _chooseImage,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(strings.get('choose_image')),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _coverUrl,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: strings.get('image_url_optional'),
                    prefixIcon: const Icon(Icons.link),
                  ),
                ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: _videoUrl,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: strings.get('video_url_optional'),
                    prefixIcon: const Icon(Icons.play_circle_outline),
                  ),
                ),
                const SizedBox(height: 13),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _breaking,
                  onChanged: _busy ? null : (value) => setState(() => _breaking = value),
                  title: Text(strings.get('mark_breaking')),
                  secondary: const Icon(Icons.campaign_outlined),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _featured,
                  onChanged: _busy ? null : (value) => setState(() => _featured = value),
                  title: Text(strings.get('mark_featured')),
                  secondary: const Icon(Icons.star_outline_rounded),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    strings.get('editor_security_note'),
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _busy ? null : () => _save('draft'),
                child: Text(strings.get('save_draft')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : () => _save('published'),
                icon: _busy
                    ? const SizedBox(
                        height: 17,
                        width: 17,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.publish_outlined),
                label: Text(strings.get('publish')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
