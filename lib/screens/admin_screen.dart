import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/app_config.dart';
import '../l10n/admin_strings.dart';
import '../services/admin_repository.dart';
import '../widgets/empty_state.dart';
import 'admin_article_editor_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final AdminRepository _repository = AdminRepository();
  Future<String>? _roleFuture;

  @override
  void initState() {
    super.initState();
    if (AppConfig.supabaseInitialized && _repository.currentUser != null) {
      _roleFuture = _repository.currentRole();
    }
  }

  void _refreshRole() {
    setState(() => _roleFuture = _repository.currentRole());
  }

  @override
  Widget build(BuildContext context) {
    final strings = AdminStrings.of(context);

    if (!AppConfig.supabaseInitialized) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.get('admin_panel'))),
        body: EmptyState(
          icon: Icons.cloud_off_outlined,
          title: strings.get('backend_title'),
          message: strings.get('backend_body'),
        ),
      );
    }

    if (_repository.currentUser == null) {
      return _AdminLoginScreen(
        repository: _repository,
        onSignedIn: _refreshRole,
      );
    }

    return FutureBuilder<String>(
      future: _roleFuture ?? _repository.currentRole(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: Text(strings.get('admin_panel'))),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: Text(strings.get('admin_panel'))),
            body: EmptyState(
              icon: Icons.error_outline,
              title: strings.get('connection_error'),
              message: snapshot.error.toString(),
              actionLabel: strings.get('retry'),
              onAction: _refreshRole,
            ),
          );
        }

        final role = snapshot.data ?? 'reader';
        if (role != 'admin' && role != 'editor') {
          return Scaffold(
            appBar: AppBar(
              title: Text(strings.get('admin_panel')),
              actions: [
                IconButton(
                  tooltip: strings.get('sign_out'),
                  onPressed: () async {
                    await _repository.signOut();
                    if (mounted) setState(() => _roleFuture = null);
                  },
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            body: EmptyState(
              icon: Icons.lock_outline_rounded,
              title: strings.get('no_admin_access'),
              message: strings.get('no_admin_access_body'),
            ),
          );
        }

        return _AdminWorkspace(
          repository: _repository,
          role: role,
        );
      },
    );
  }
}

class _AdminLoginScreen extends StatefulWidget {
  const _AdminLoginScreen({
    required this.repository,
    required this.onSignedIn,
  });

  final AdminRepository repository;
  final VoidCallback onSignedIn;

  @override
  State<_AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<_AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.repository.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      widget.onSignedIn();
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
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
      appBar: AppBar(title: Text(strings.get('admin_panel'))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.admin_panel_settings_rounded,
                        size: 54,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        strings.get('admin_sign_in'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        strings.get('admin_sign_in_note'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 22),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.username, AutofillHints.email],
                        decoration: InputDecoration(
                          labelText: strings.get('email'),
                          prefixIcon: const Icon(Icons.email_outlined),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (!text.contains('@') || !text.contains('.')) {
                            return strings.get('valid_email');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 13),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _hidePassword,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: strings.get('password'),
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _hidePassword = !_hidePassword),
                            icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off),
                          ),
                        ),
                        validator: (value) => (value ?? '').length < 8
                            ? strings.get('password_too_short')
                            : null,
                        onFieldSubmitted: (_) => _signIn(),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _busy ? null : _signIn,
                        icon: _busy
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.login),
                        label: Text(strings.get('sign_in')),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        strings.get('admin_security_note'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminWorkspace extends StatefulWidget {
  const _AdminWorkspace({
    required this.repository,
    required this.role,
  });

  final AdminRepository repository;
  final String role;

  @override
  State<_AdminWorkspace> createState() => _AdminWorkspaceState();
}

class _AdminWorkspaceState extends State<_AdminWorkspace> {
  late Future<List<Map<String, dynamic>>> _articles;

  @override
  void initState() {
    super.initState();
    _articles = widget.repository.loadArticles();
  }

  void _refresh() {
    setState(() => _articles = widget.repository.loadArticles());
  }

  Future<void> _openEditor([Map<String, dynamic>? article]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AdminArticleEditorScreen(article: article),
      ),
    );
    if (changed == true && mounted) _refresh();
  }

  Future<void> _changeStatus(Map<String, dynamic> article, String status) async {
    try {
      await widget.repository.updateArticleStatus(
        (article['id'] as num).toInt(),
        status,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AdminStrings.of(context).get('saved'))),
        );
      }
      _refresh();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AdminStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.get('admin_panel')),
        actions: [
          IconButton(
            tooltip: strings.get('refresh'),
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: strings.get('sign_out'),
            onPressed: () async {
              await widget.repository.signOut();
              if (mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: Text(strings.get('new_article')),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _refresh(),
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _articles,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 70),
                  EmptyState(
                    icon: Icons.error_outline,
                    title: strings.get('connection_error'),
                    message: snapshot.error.toString(),
                    actionLabel: strings.get('retry'),
                    onAction: _refresh,
                  ),
                ],
              );
            }

            final articles = snapshot.data ?? const <Map<String, dynamic>>[];
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.verified_user_outlined, color: theme.colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${strings.get('role')}: ${widget.role == 'admin' ? strings.get('admin_role') : strings.get('editor_role')}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        articles.length.toString(),
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  strings.get('manage_articles'),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                if (articles.isEmpty)
                  EmptyState(
                    icon: Icons.article_outlined,
                    title: strings.get('no_articles_admin'),
                    message: strings.get('create_first_article'),
                  )
                else
                  for (final article in articles)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _AdminArticleTile(
                        article: article,
                        onEdit: () => _openEditor(article),
                        onStatus: (status) => _changeStatus(article, status),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AdminArticleTile extends StatelessWidget {
  const _AdminArticleTile({
    required this.article,
    required this.onEdit,
    required this.onStatus,
  });

  final Map<String, dynamic> article;
  final VoidCallback onEdit;
  final ValueChanged<String> onStatus;

  @override
  Widget build(BuildContext context) {
    final strings = AdminStrings.of(context);
    final theme = Theme.of(context);
    final status = article['status'] as String? ?? 'draft';
    final id = (article['id'] as num?)?.toInt() ?? 0;
    final categoryValue = article['categories'];
    final category = categoryValue is Map ? categoryValue['name_ps'] as String? : null;
    final label = switch (status) {
      'published' => strings.get('published'),
      'archived' => strings.get('archived'),
      _ => strings.get('draft'),
    };
    final color = switch (status) {
      'published' => Colors.green,
      'archived' => theme.colorScheme.onSurfaceVariant,
      _ => Colors.orange,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(Icons.article_outlined, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article['title'] as String? ?? '—',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    [if (category != null) category, '#$id'].join(' • '),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: strings.get('article_actions'),
              onSelected: (value) {
                if (value == 'edit') {
                  onEdit();
                } else {
                  onStatus(value);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'edit', child: Text(strings.get('edit'))),
                if (status != 'published')
                  PopupMenuItem(value: 'published', child: Text(strings.get('publish'))),
                if (status != 'draft')
                  PopupMenuItem(value: 'draft', child: Text(strings.get('move_to_draft'))),
                if (status != 'archived')
                  PopupMenuItem(value: 'archived', child: Text(strings.get('archive'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
