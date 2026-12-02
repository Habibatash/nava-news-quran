import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/app_config.dart';
import '../l10n/admin_strings.dart';
import '../services/admin_repository.dart';
import '../widgets/empty_state.dart';
import 'admin_article_editor_screen.dart';
import 'admin_users_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final AdminRepository _repository = AdminRepository();
  Future<String>? _roleFuture;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    if (AppConfig.supabaseInitialized) {
      if (_repository.currentUser != null) {
        _roleFuture = _repository.currentRole();
      }
      // Supabase Flutter processes the incoming native callback and emits the
      // authenticated session here, including when NAVA was already open.
      _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.passwordRecovery) {
          AppConfig.passwordRecoveryPending = true;
        }
        if (!mounted) return;
        setState(() {
          _roleFuture = state.session == null ? null : _repository.currentRole();
        });
      });
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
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

    if (AppConfig.passwordRecoveryPending && _repository.currentUser != null) {
      return _AdminSetPasswordScreen(
        repository: _repository,
        onCompleted: () {
          AppConfig.passwordRecoveryPending = false;
          _refreshRole();
        },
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
              message: strings.errorMessage(snapshot.error!),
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

  Future<void> _sendPasswordReset() async {
    final email = _emailController.text.trim();
    final strings = AdminStrings.of(context);
    if (!email.contains('@') || !email.contains('.')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.get('valid_email'))),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.repository.sendPasswordRecovery(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.get('password_reset_sent'))),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.errorMessage(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
          SnackBar(content: Text(AdminStrings.of(context).errorMessage(error))),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AdminStrings.of(context).errorMessage(error))),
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
                      TextButton.icon(
                        onPressed: _busy ? null : _sendPasswordReset,
                        icon: const Icon(Icons.lock_reset_rounded),
                        label: Text(strings.get('reset_password')),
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

class _AdminSetPasswordScreen extends StatefulWidget {
  const _AdminSetPasswordScreen({required this.repository, required this.onCompleted});
  final AdminRepository repository;
  final VoidCallback onCompleted;
  @override
  State<_AdminSetPasswordScreen> createState() => _AdminSetPasswordScreenState();
}

class _AdminSetPasswordScreenState extends State<_AdminSetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _hide = true;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final strings = AdminStrings.of(context);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.repository.updatePassword(_password.text);
      AppConfig.passwordRecoveryPending = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.get('password_updated'))),
      );
      widget.onCompleted();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.errorMessage(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AdminStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.get('reset_password'))),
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
                      TextFormField(
                        controller: _password,
                        obscureText: _hide,
                        decoration: InputDecoration(
                          labelText: strings.get('new_password'),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _hide = !_hide),
                            icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                          ),
                        ),
                        validator: (value) => (value ?? '').length < 8
                            ? strings.get('password_too_short')
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirm,
                        obscureText: _hide,
                        decoration: InputDecoration(labelText: strings.get('confirm_password')),
                        validator: (value) => value != _password.text
                            ? strings.get('password_mismatch')
                            : null,
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _busy ? null : _save,
                        child: _busy
                            ? const SizedBox(
                                width: 18, height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(strings.get('password_updated')),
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
  late Future<({
    List<Map<String, dynamic>> articles,
    List<Map<String, dynamic>> comments,
  })> _dashboard;

  @override
  void initState() {
    super.initState();
    _dashboard = _loadDashboard();
  }

  Future<({
    List<Map<String, dynamic>> articles,
    List<Map<String, dynamic>> comments,
  })> _loadDashboard() async {
    final values = await Future.wait([
      widget.repository.loadArticles(),
      widget.repository.loadPendingComments(),
    ]);
    return (articles: values[0], comments: values[1]);
  }

  void _refresh() {
    setState(() => _dashboard = _loadDashboard());
  }

  Future<void> _openEditor([Map<String, dynamic>? article]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AdminArticleEditorScreen(article: article),
      ),
    );
    if (changed == true && mounted) _refresh();
  }

  Future<void> _moderateComment(Map<String, dynamic> comment, String status) async {
    final id = (comment['id'] as num?)?.toInt();
    if (id == null) return;
    try {
      await widget.repository.moderateComment(commentId: id, status: status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AdminStrings.of(context).get(
            status == 'published' ? 'comment_approved' : 'comment_rejected',
          ))),
        );
        _refresh();
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AdminStrings.of(context).errorMessage(error))));
    }
  }

  Future<void> _deleteArticle(Map<String, dynamic> article) async {
    final strings = AdminStrings.of(context);
    final id = (article['id'] as num?)?.toInt();
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.get('delete_article')),
        content: Text(strings.get('confirm_delete_article')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.get('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(dialogContext).colorScheme.error),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.get('delete_article')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.repository.deleteArticle(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.get('article_deleted'))),
        );
        _refresh();
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AdminStrings.of(context).errorMessage(error))));
    }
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
          SnackBar(content: Text(AdminStrings.of(context).errorMessage(error))),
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
        child: FutureBuilder<({
          List<Map<String, dynamic>> articles,
          List<Map<String, dynamic>> comments,
        })>(
          future: _dashboard,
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
                    message: strings.errorMessage(snapshot.error!),
                    actionLabel: strings.get('retry'),
                    onAction: _refresh,
                  ),
                ],
              );
            }

            final dashboard = snapshot.data!;
            final articles = dashboard.articles;
            final comments = dashboard.comments;
            final publishedCount = articles.where((item) => item['status'] == 'published').length;
            final draftCount = articles.where((item) => item['status'] == 'draft').length;
            final totalViews = articles.fold<int>(
              0,
              (sum, item) => sum + ((item['view_count'] as num?)?.toInt() ?? 0),
            );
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
                const SizedBox(height: 15),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    _AdminMetricCard(icon: Icons.article_outlined, label: strings.get('total_articles'), value: articles.length.toString()),
                    _AdminMetricCard(icon: Icons.public, label: strings.get('published_count'), value: publishedCount.toString()),
                    _AdminMetricCard(icon: Icons.edit_note_rounded, label: strings.get('draft_count'), value: draftCount.toString()),
                    _AdminMetricCard(icon: Icons.visibility_outlined, label: strings.get('total_views'), value: totalViews.toString()),
                  ],
                ),
                if (widget.role == 'admin') ...[
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.manage_accounts_outlined),
                      title: Text(strings.get('manage_users')),
                      subtitle: Text(strings.get('manage_users_note')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AdminUsersScreen(repository: widget.repository),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Text(strings.get('comments_queue'),
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                    ),
                    if (comments.isNotEmpty)
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: theme.colorScheme.errorContainer,
                        child: Text(comments.length.toString()),
                      ),
                  ],
                ),
                const SizedBox(height: 9),
                if (comments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(strings.get('no_pending_comments'),
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  )
                else
                  for (final comment in comments)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: _PendingCommentCard(
                        comment: comment,
                        articleTitle: (comment['articles'] is Map
                            ? (comment['articles'] as Map)['title'] as String?
                            : null) ?? strings.get('article'),
                        onApprove: () => _moderateComment(comment, 'published'),
                        onReject: () => _moderateComment(comment, 'rejected'),
                      ),
                    ),
                const SizedBox(height: 16),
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
                        onDelete: () => _deleteArticle(article),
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
    required this.onDelete,
  });

  final Map<String, dynamic> article;
  final VoidCallback onEdit;
  final ValueChanged<String> onStatus;
  final VoidCallback onDelete;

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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          [if (category != null) category, '#$id'].join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.visibility_outlined, size: 14),
                      const SizedBox(width: 3),
                      Text(((article['view_count'] as num?)?.toInt() ?? 0).toString(),
                        style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                    ],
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
                } else if (value == 'delete') {
                  onDelete();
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
                PopupMenuItem(
                  value: 'delete',
                  child: Text(strings.get('delete_article'), style: TextStyle(color: theme.colorScheme.error)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminMetricCard extends StatelessWidget {
  const _AdminMetricCard({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 148,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 20),
          const SizedBox(height: 7),
          Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
          Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _PendingCommentCard extends StatelessWidget {
  const _PendingCommentCard({
    required this.comment, required this.articleTitle,
    required this.onApprove, required this.onReject,
  });
  final Map<String, dynamic> comment;
  final String articleTitle;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final strings = AdminStrings.of(context);
    final theme = Theme.of(context);
    final body = comment['body'] as String? ?? '';
    final authorId = comment['user_id'] as String? ?? '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(articleTitle, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Text(body, style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
            const SizedBox(height: 7),
            Text('${strings.get('reader')} · ${authorId.length > 8 ? authorId.substring(0, 8) : authorId}',
              style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: OutlinedButton.icon(onPressed: onReject,
                  icon: const Icon(Icons.close_rounded), label: Text(strings.get('reject_comment')))),
                const SizedBox(width: 9),
                Expanded(child: FilledButton.icon(onPressed: onApprove,
                  icon: const Icon(Icons.check_rounded), label: Text(strings.get('approve_comment')))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
